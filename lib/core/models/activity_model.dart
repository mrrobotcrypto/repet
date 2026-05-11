/// Represents a single GitHub PushEvent parsed from the Public Events API.
class GitHubEvent {
  /// Unique event ID from GitHub.
  final String id;

  /// Event type (e.g. "PushEvent").
  final String type;

  /// Repository full name (e.g. "user/repo").
  final String repoName;

  /// Number of commits in this push.
  final int commitCount;

  /// Commit messages (if available).
  final List<String> commitMessages;

  /// When this event was created (UTC).
  final DateTime createdAt;

  const GitHubEvent({
    required this.id,
    required this.type,
    required this.repoName,
    required this.commitCount,
    required this.commitMessages,
    required this.createdAt,
  });

  /// Parses a single event from the GitHub API JSON response.
  factory GitHubEvent.fromApiJson(Map<String, dynamic> json) {
    final repo = json['repo'] as Map<String, dynamic>?;
    final payload = json['payload'] as Map<String, dynamic>?;
    final commits = payload?['commits'] as List<dynamic>? ?? [];

    return GitHubEvent(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      repoName: repo?['name'] as String? ?? 'unknown/unknown',
      commitCount: payload?['size'] as int? ?? commits.length,
      commitMessages: commits
          .map((c) => (c as Map<String, dynamic>)['message'] as String? ?? '')
          .where((msg) => msg.isNotEmpty)
          .toList(),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  /// Whether this event is a PushEvent.
  bool get isPushEvent => type == 'PushEvent';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'repoName': repoName,
      'commitCount': commitCount,
      'commitMessages': commitMessages,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory GitHubEvent.fromJson(Map<String, dynamic> json) {
    return GitHubEvent(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      repoName: json['repoName'] as String? ?? '',
      commitCount: json['commitCount'] as int? ?? 0,
      commitMessages: (json['commitMessages'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now().toUtc(),
    );
  }

  @override
  String toString() =>
      'GitHubEvent($type, repo: $repoName, commits: $commitCount, at: $createdAt)';
}

// ─────────────────────────────────────────────
// Activity Summary
// ─────────────────────────────────────────────

/// An aggregated summary of recent GitHub activity.
///
/// This is produced after checking the API and is used to update the pet's state.
class ActivitySummary {
  /// GitHub username this summary belongs to.
  final String username;

  /// Total PushEvent commits in the last 24 hours.
  final int recentCommitCount;

  /// Total PushEvent occurrences in the last 24 hours.
  final int recentPushEventCount;

  /// Timestamp of the most recent commit (null if none found).
  final DateTime? lastCommitDate;

  /// When this summary was generated (UTC).
  final DateTime checkedAt;

  /// The most recent push events (for display purposes, max 10).
  final List<GitHubEvent> recentEvents;

  /// Most active repository in the last 24h (by commit count).
  final String? topRepository;

  const ActivitySummary({
    required this.username,
    required this.recentCommitCount,
    required this.recentPushEventCount,
    required this.lastCommitDate,
    required this.checkedAt,
    this.recentEvents = const [],
    this.topRepository,
  });

  /// Creates an empty summary (no activity detected).
  factory ActivitySummary.empty(String username) {
    return ActivitySummary(
      username: username,
      recentCommitCount: 0,
      recentPushEventCount: 0,
      lastCommitDate: null,
      checkedAt: DateTime.now().toUtc(),
    );
  }

  /// Whether the user has committed in the last 24 hours.
  bool get hasRecentActivity => recentCommitCount > 0;

  /// Time elapsed since the last commit (null if no commit found).
  Duration? get timeSinceLastCommit {
    if (lastCommitDate == null) return null;
    return DateTime.now().toUtc().difference(lastCommitDate!);
  }

  /// Human-readable "time ago" string for the last commit.
  String get lastCommitTimeAgo {
    final duration = timeSinceLastCommit;
    if (duration == null) return 'Hiç commit yok';

    if (duration.inMinutes < 1) return 'Az önce';
    if (duration.inMinutes < 60) return '${duration.inMinutes} dakika önce';
    if (duration.inHours < 24) return '${duration.inHours} saat önce';
    if (duration.inDays == 1) return 'Dün';
    return '${duration.inDays} gün önce';
  }

  // ── Serialization ──

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'recentCommitCount': recentCommitCount,
      'recentPushEventCount': recentPushEventCount,
      'lastCommitDate': lastCommitDate?.toIso8601String(),
      'checkedAt': checkedAt.toIso8601String(),
      'recentEvents': recentEvents.map((e) => e.toJson()).toList(),
      'topRepository': topRepository,
    };
  }

  factory ActivitySummary.fromJson(Map<String, dynamic> json) {
    return ActivitySummary(
      username: json['username'] as String? ?? '',
      recentCommitCount: json['recentCommitCount'] as int? ?? 0,
      recentPushEventCount: json['recentPushEventCount'] as int? ?? 0,
      lastCommitDate: json['lastCommitDate'] != null
          ? DateTime.parse(json['lastCommitDate'] as String)
          : null,
      checkedAt: json['checkedAt'] != null
          ? DateTime.parse(json['checkedAt'] as String)
          : DateTime.now().toUtc(),
      recentEvents: (json['recentEvents'] as List<dynamic>?)
              ?.map((e) => GitHubEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      topRepository: json['topRepository'] as String?,
    );
  }

  @override
  String toString() =>
      'ActivitySummary(user: $username, commits: $recentCommitCount, '
      'lastCommit: $lastCommitTimeAgo)';
}
