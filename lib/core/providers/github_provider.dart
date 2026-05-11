import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/activity_model.dart';
import '../services/github_service.dart';
import '../services/storage_service.dart';
import 'pet_provider.dart';

// ─────────────────────────────────────────────
// GitHub Check State
// ─────────────────────────────────────────────

enum GitHubCheckStatus { idle, loading, success, error }

class GitHubState {
  final GitHubCheckStatus status;
  final ActivitySummary? lastActivity;
  final DateTime? lastCheckTime;
  final String? errorMessage;
  final bool isRateLimited;

  const GitHubState({
    this.status = GitHubCheckStatus.idle,
    this.lastActivity,
    this.lastCheckTime,
    this.errorMessage,
    this.isRateLimited = false,
  });

  const GitHubState.initial()
      : status = GitHubCheckStatus.idle,
        lastActivity = null,
        lastCheckTime = null,
        errorMessage = null,
        isRateLimited = false;

  GitHubState copyWith({
    GitHubCheckStatus? status,
    ActivitySummary? lastActivity,
    DateTime? lastCheckTime,
    String? errorMessage,
    bool? isRateLimited,
  }) {
    return GitHubState(
      status: status ?? this.status,
      lastActivity: lastActivity ?? this.lastActivity,
      lastCheckTime: lastCheckTime ?? this.lastCheckTime,
      errorMessage: errorMessage,
      isRateLimited: isRateLimited ?? this.isRateLimited,
    );
  }

  /// Whether enough time has passed to allow another API check (6 hours).
  bool get canCheck {
    if (lastCheckTime == null) return true;
    final elapsed = DateTime.now().toUtc().difference(lastCheckTime!);
    return elapsed >= const Duration(hours: 6);
  }

  /// Time remaining until next check is allowed.
  Duration get timeUntilNextCheck {
    if (lastCheckTime == null) return Duration.zero;
    final nextCheck = lastCheckTime!.add(const Duration(hours: 6));
    final remaining = nextCheck.difference(DateTime.now().toUtc());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// Human-readable string for time until next check.
  String get nextCheckDisplay {
    final d = timeUntilNextCheck;
    if (d == Duration.zero) return 'Şimdi kontrol edilebilir';
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours > 0) return '${hours}s ${minutes}dk sonra';
    return '${minutes}dk sonra';
  }
}

// ─────────────────────────────────────────────
// GitHub Notifier (Riverpod 3.x Notifier)
// ─────────────────────────────────────────────

class GitHubNotifier extends Notifier<GitHubState> {
  late final GitHubService _githubService;
  late final StorageService _storage;

  @override
  GitHubState build() {
    _githubService = GitHubService();
    _storage = StorageService();

    // Load cached activity on init
    final savedActivity = _storage.loadActivitySummary();
    if (savedActivity != null) {
      return GitHubState(
        status: GitHubCheckStatus.success,
        lastActivity: savedActivity,
        lastCheckTime: savedActivity.checkedAt,
      );
    }

    return const GitHubState.initial();
  }

  // ── Public API ──

  /// Checks the GitHub API for recent activity.
  ///
  /// Respects the 6-hour cooldown unless [force] is true.
  /// Updates the pet state based on the result.
  Future<void> checkActivity({bool force = false}) async {
    final username = _storage.getUsername();
    if (username == null || username.isEmpty) {
      state = state.copyWith(
        status: GitHubCheckStatus.error,
        errorMessage: 'GitHub kullanıcı adı ayarlanmamış.',
      );
      return;
    }

    // Respect 6-hour cooldown (unless forced)
    if (!force && !state.canCheck) {
      return;
    }

    // Start loading
    state = state.copyWith(
      status: GitHubCheckStatus.loading,
      errorMessage: null,
    );

    try {
      final result = await _githubService.checkActivity(username);
      final now = DateTime.now().toUtc();

      // Build activity summary
      final summary = ActivitySummary(
        username: username,
        recentCommitCount: result.commitCount,
        recentPushEventCount: result.pushEventCount,
        lastCommitDate: result.lastCommitDate,
        checkedAt: now,
      );

      // Persist activity summary
      await _storage.saveActivitySummary(summary);

      // Update state
      state = state.copyWith(
        status: GitHubCheckStatus.success,
        lastActivity: summary,
        lastCheckTime: now,
        isRateLimited: false,
      );

      // ── Update pet based on result ──
      final petNotifier = ref.read(petProvider.notifier);

      if (result.hasRecentActivity) {
        await petNotifier.onCommitDetected(
          commitCount: result.commitCount,
          commitDate: result.lastCommitDate!,
        );
      } else {
        await petNotifier.onNoActivity();
      }
    } on NetworkException catch (e) {
      state = state.copyWith(
        status: GitHubCheckStatus.error,
        errorMessage: e.message,
      );
    } on RateLimitException catch (e) {
      state = state.copyWith(
        status: GitHubCheckStatus.error,
        errorMessage: e.message,
        isRateLimited: true,
      );
    } on UserNotFoundException catch (e) {
      state = state.copyWith(
        status: GitHubCheckStatus.error,
        errorMessage: e.message,
      );
    } on GitHubApiException catch (e) {
      state = state.copyWith(
        status: GitHubCheckStatus.error,
        errorMessage: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        status: GitHubCheckStatus.error,
        errorMessage: 'Beklenmeyen hata: $e',
      );
    }
  }

  /// Forces an immediate API check, ignoring the 6-hour cooldown.
  Future<void> forceCheck() async {
    await checkActivity(force: true);
  }

  /// Validates a GitHub username by checking the user endpoint.
  /// Returns true if the user exists.
  Future<bool> validateUsername(String username) async {
    try {
      return await _githubService.validateUsername(username);
    } on GitHubApiException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Clears cached activity (e.g. when user changes GitHub username).
  void clearActivity() {
    state = const GitHubState.initial();
  }
}

// ─────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────

final githubProvider = NotifierProvider<GitHubNotifier, GitHubState>(
  GitHubNotifier.new,
);
