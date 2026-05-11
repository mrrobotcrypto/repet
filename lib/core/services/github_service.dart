import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

// ─────────────────────────────────────────────
// Custom Exceptions
// ─────────────────────────────────────────────

/// Base exception for all GitHub API errors.
sealed class GitHubApiException implements Exception {
  final String message;
  const GitHubApiException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when the device has no network connectivity or request times out.
class NetworkException extends GitHubApiException {
  const NetworkException([super.message = 'Ağ bağlantısı kurulamadı.']);
}

/// Thrown when GitHub API rate limit is exhausted or critically low.
class RateLimitException extends GitHubApiException {
  final int remaining;
  final DateTime? resetTime;

  const RateLimitException({
    this.remaining = 0,
    this.resetTime,
    String message = 'GitHub API istek limiti aşıldı.',
  }) : super(message);
}

/// Thrown when the requested GitHub username does not exist.
class UserNotFoundException extends GitHubApiException {
  final String username;

  const UserNotFoundException(this.username)
      : super('Kullanıcı bulunamadı: $username');
}

/// Thrown for any other unexpected API error (5xx, unknown status codes, etc.).
class UnexpectedApiException extends GitHubApiException {
  final int statusCode;

  const UnexpectedApiException(this.statusCode, [String? message])
      : super(message ?? 'Beklenmeyen API hatası: $statusCode');
}

// ─────────────────────────────────────────────
// Activity Result Model
// ─────────────────────────────────────────────

/// Holds the result of a GitHub activity check.
class GitHubActivityResult {
  /// Number of PushEvent commits in the last 24 hours.
  final int commitCount;

  /// Timestamp of the most recent commit (null if no commits found).
  final DateTime? lastCommitDate;

  /// Total number of PushEvent occurrences in the last 24 hours.
  final int pushEventCount;

  const GitHubActivityResult({
    required this.commitCount,
    required this.lastCommitDate,
    required this.pushEventCount,
  });

  /// Convenience: whether there is any recent activity.
  bool get hasRecentActivity => commitCount > 0;

  @override
  String toString() =>
      'GitHubActivityResult(commits: $commitCount, lastCommit: $lastCommitDate, pushEvents: $pushEventCount)';
}

// ─────────────────────────────────────────────
// GitHub Service (Singleton)
// ─────────────────────────────────────────────

class GitHubService {
  // ── Singleton ──
  static final GitHubService _instance = GitHubService._internal();
  factory GitHubService() => _instance;
  GitHubService._internal();

  // ── Constants ──
  static const String _baseUrl = 'https://api.github.com';
  static const int _perPage = 100; // Max items per page
  static const int _maxPages = 3; // Max pages to fetch (300 events)
  static const int _rateLimitThreshold = 5; // Minimum remaining before blocking
  static const Duration _requestTimeout = Duration(seconds: 15);

  // ── State ──
  int _rateLimitRemaining = 60;
  DateTime? _rateLimitResetTime;

  /// Current remaining rate limit (read-only).
  int get rateLimitRemaining => _rateLimitRemaining;

  /// When the rate limit will reset (read-only).
  DateTime? get rateLimitResetTime => _rateLimitResetTime;

  // ──────────────────────────────────────────
  // Public API
  // ──────────────────────────────────────────

  /// Checks the given [username]'s public GitHub activity over the last 24 hours.
  ///
  /// Returns a [GitHubActivityResult] containing the total commit count
  /// and the timestamp of the most recent commit.
  ///
  /// Throws:
  /// - [NetworkException] on connectivity / timeout issues
  /// - [RateLimitException] if rate limit is critically low
  /// - [UserNotFoundException] if the user doesn't exist (404)
  /// - [UnexpectedApiException] for any other HTTP errors
  Future<GitHubActivityResult> checkActivity(String username) async {
    // Guard: check cached rate limit before making any request
    if (_rateLimitRemaining < _rateLimitThreshold) {
      // If we know when the limit resets, check if it has already passed
      if (_rateLimitResetTime != null &&
          DateTime.now().isAfter(_rateLimitResetTime!)) {
        // Reset time has passed; optimistically allow the request
        _rateLimitRemaining = _rateLimitThreshold;
      } else {
        throw RateLimitException(
          remaining: _rateLimitRemaining,
          resetTime: _rateLimitResetTime,
          message:
              'Rate limit çok düşük ($_rateLimitRemaining). '
              'Reset zamanı: ${_rateLimitResetTime?.toLocal() ?? "bilinmiyor"}',
        );
      }
    }

    final now = DateTime.now().toUtc();
    final cutoff = now.subtract(const Duration(hours: 48));

    int totalCommits = 0;
    int totalPushEvents = 0;
    DateTime? latestCommitDate;

    // Paginate through events (max _maxPages pages)
    for (int page = 1; page <= _maxPages; page++) {
      final events = await _fetchEventsPage(username, page);

      // Empty page means no more events
      if (events.isEmpty) break;

      bool reachedOlderEvents = false;

      for (final event in events) {
        final type = event['type'] as String?;
        final createdAtStr = event['created_at'] as String?;

        if (createdAtStr == null) continue;

        final createdAt = DateTime.tryParse(createdAtStr);
        if (createdAt == null) continue;

        // Events are sorted newest-first; if we hit one older than cutoff, stop
        if (createdAt.isBefore(cutoff)) {
          reachedOlderEvents = true;
          break;
        }

        // Count accepted activity types
        const acceptedTypes = ['PushEvent', 'CreateEvent', 'IssuesEvent', 'PullRequestEvent', 'WatchEvent'];
        
        if (acceptedTypes.contains(type)) {
          totalPushEvents++;
          debugPrint('Activity Found: $type at $createdAt');

          if (type == 'PushEvent') {
            // Extract commit count from payload.size
            final payload = event['payload'] as Map<String, dynamic>?;
            final commitSize = payload?['size'] as int? ?? 0;
            totalCommits += commitSize > 0 ? commitSize : 1; // Fallback to 1 if size is 0
          } else {
            // For other events (issue, star, repo create), treat as 1 activity unit
            totalCommits += 1;
          }

          // Track the latest activity date
          if (latestCommitDate == null || createdAt.isAfter(latestCommitDate)) {
            latestCommitDate = createdAt;
          }
        }
      }

      if (reachedOlderEvents) break;

      // If we got fewer events than per_page, there are no more pages
      if (events.length < _perPage) break;
    }

    debugPrint('Check Complete. Total Activity in 48h: $totalCommits units');

    return GitHubActivityResult(
      commitCount: totalCommits,
      lastCommitDate: latestCommitDate,
      pushEventCount: totalPushEvents,
    );
  }

  /// Validates that a GitHub username exists by checking the user endpoint.
  /// Returns `true` if the user exists, `false` otherwise.
  Future<bool> validateUsername(String username) async {
    try {
      final uri = Uri.parse('$_baseUrl/users/$username');
      final response = await http.get(uri, headers: _headers).timeout(
        _requestTimeout,
      );
      _updateRateLimit(response.headers);
      return response.statusCode == 200;
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('İstek zaman aşımına uğradı.');
    }
  }

  // ──────────────────────────────────────────
  // Private Helpers
  // ──────────────────────────────────────────

  /// Fetches a single page of public events for [username].
  Future<List<Map<String, dynamic>>> _fetchEventsPage(
    String username,
    int page,
  ) async {
    final uri = Uri.parse(
      '$_baseUrl/users/$username/events/public?per_page=$_perPage&page=$page',
    );

    try {
      final response = await http
          .get(uri, headers: _headers)
          .timeout(_requestTimeout);

      // Update cached rate limit info from response headers
      _updateRateLimit(response.headers);

      switch (response.statusCode) {
        case 200:
          final List<dynamic> body = jsonDecode(response.body);
          return body.cast<Map<String, dynamic>>();

        case 404:
          throw UserNotFoundException(username);

        case 403:
          // Usually rate limit exceeded
          throw RateLimitException(
            remaining: _rateLimitRemaining,
            resetTime: _rateLimitResetTime,
          );

        default:
          throw UnexpectedApiException(response.statusCode);
      }
    } on GitHubApiException {
      rethrow; // Don't wrap our own exceptions
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException('İstek zaman aşımına uğradı.');
    } on FormatException {
      throw const UnexpectedApiException(
        200,
        'API yanıtı geçerli JSON formatında değil.',
      );
    }
  }

  /// Reads rate limit headers from the GitHub API response.
  void _updateRateLimit(Map<String, String> headers) {
    // X-RateLimit-Remaining: number of requests remaining
    final remainingStr = headers['x-ratelimit-remaining'];
    if (remainingStr != null) {
      _rateLimitRemaining = int.tryParse(remainingStr) ?? _rateLimitRemaining;
    }

    // X-RateLimit-Reset: Unix timestamp of when limit resets
    final resetStr = headers['x-ratelimit-reset'];
    if (resetStr != null) {
      final resetEpoch = int.tryParse(resetStr);
      if (resetEpoch != null) {
        _rateLimitResetTime = DateTime.fromMillisecondsSinceEpoch(
          resetEpoch * 1000,
          isUtc: true,
        );
      }
    }
  }

  /// Standard headers for GitHub API requests.
  Map<String, String> get _headers => {
    'Accept': 'application/vnd.github.v3+json',
    'User-Agent': 'Repet-Flutter-App',
  };
}
