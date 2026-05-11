/// Represents the possible states of the virtual pet.
enum PetState {
  /// Pet is well-fed and happy (committed within the last 24h).
  happy,

  /// Pet is getting hungry (no activity for 1–2 days).
  hungry,

  /// Pet is starving and visibly weak (no activity for 3–4 days).
  starving,

  /// Pet has died (no activity for 5+ consecutive days, health = 0).
  dead,
}

/// Represents the virtual pet and its health/activity state.
///
/// Health is an integer from 0 to [maxHealth] (100).
/// Each inactive day deducts [healthPerDay] (20) points.
/// A commit resets health to [maxHealth].
/// At 0 health (5 consecutive inactive days), the pet dies.
class PetModel {
  // ── Constants ──
  static const int maxHealth = 100;
  static const int healthPerDay = 20;
  static const int daysUntilDeath = 5; // maxHealth / healthPerDay

  /// Pet's display name.
  final String name;

  /// Current health points (0–100).
  final int health;

  /// Current state derived from health and activity.
  final PetState state;

  /// Timestamp of the last detected GitHub commit (UTC).
  final DateTime? lastCommitDate;

  /// Timestamp of the last successful API check (UTC).
  final DateTime? lastCheckDate;

  /// Number of consecutive days with at least one commit.
  final int currentStreak;

  /// Longest streak ever recorded for this pet.
  final int longestStreak;

  /// Total number of commits tracked over the pet's lifetime.
  final int totalCommits;

  /// Number of consecutive inactive days (no commits).
  final int inactiveDays;

  /// Whether the pet was previously dead and has been revived.
  final bool wasRevived;

  /// Total number of times the pet has been revived.
  final int reviveCount;

  /// Timestamp when the pet was first created (UTC).
  final DateTime createdAt;

  const PetModel({
    this.name = 'Repet',
    this.health = maxHealth,
    this.state = PetState.happy,
    this.lastCommitDate,
    this.lastCheckDate,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalCommits = 0,
    this.inactiveDays = 0,
    this.wasRevived = false,
    this.reviveCount = 0,
    required this.createdAt,
  });

  /// Creates a brand-new pet with full health.
  factory PetModel.newPet({String name = 'Repet'}) {
    return PetModel(
      name: name,
      createdAt: DateTime.now().toUtc(),
    );
  }

  // ──────────────────────────────────────────
  // State Transitions
  // ──────────────────────────────────────────

  /// Called when new commit activity is detected.
  ///
  /// Resets health to max, updates streak, and revives pet if dead.
  PetModel onCommitDetected({
    required int newCommits,
    required DateTime commitDate,
  }) {
    final wasDead = state == PetState.dead;
    final updatedStreak = currentStreak + 1;

    return copyWith(
      health: maxHealth,
      state: PetState.happy,
      lastCommitDate: commitDate,
      lastCheckDate: DateTime.now().toUtc(),
      currentStreak: updatedStreak,
      longestStreak:
          updatedStreak > longestStreak ? updatedStreak : longestStreak,
      totalCommits: totalCommits + newCommits,
      inactiveDays: 0,
      wasRevived: wasDead ? true : wasRevived,
      reviveCount: wasDead ? reviveCount + 1 : reviveCount,
    );
  }

  /// Called when an API check finds no activity in the last 24 hours.
  ///
  /// Deducts health, updates inactive days, and transitions pet state.
  PetModel onNoActivity() {
    // If already dead, do nothing
    if (state == PetState.dead) return this;

    final newInactiveDays = inactiveDays + 1;
    final newHealth = (health - healthPerDay).clamp(0, maxHealth);
    final newState = _calculateState(newHealth, newInactiveDays);

    return copyWith(
      health: newHealth,
      state: newState,
      lastCheckDate: DateTime.now().toUtc(),
      currentStreak: 0,
      inactiveDays: newInactiveDays,
    );
  }

  /// Recalculates health and state based on the actual number of
  /// inactive days since the last commit. Useful when the app hasn't
  /// been opened for multiple days.
  PetModel recalculateFromLastCommit() {
    if (lastCommitDate == null) return this;

    final now = DateTime.now().toUtc();
    final daysSinceLastCommit = now.difference(lastCommitDate!).inDays;

    if (daysSinceLastCommit <= 0) {
      // Still within the active day
      return copyWith(
        state: PetState.happy,
        health: maxHealth,
        inactiveDays: 0,
        lastCheckDate: now,
      );
    }

    final newHealth =
        (maxHealth - (daysSinceLastCommit * healthPerDay)).clamp(0, maxHealth);
    final newState = _calculateState(newHealth, daysSinceLastCommit);

    return copyWith(
      health: newHealth,
      state: newState,
      inactiveDays: daysSinceLastCommit,
      currentStreak: 0,
      lastCheckDate: now,
    );
  }

  // ──────────────────────────────────────────
  // State Calculation
  // ──────────────────────────────────────────

  /// Determines the pet's visual state from health and inactive days.
  static PetState _calculateState(int health, int inactiveDays) {
    if (health <= 0) return PetState.dead;
    if (inactiveDays >= 3) return PetState.starving;
    if (inactiveDays >= 1) return PetState.hungry;
    return PetState.happy;
  }

  // ──────────────────────────────────────────
  // Computed Properties
  // ──────────────────────────────────────────

  /// Health percentage (0.0 – 1.0) for progress bar rendering.
  double get healthPercentage => health / maxHealth;

  /// Whether the pet is currently alive.
  bool get isAlive => state != PetState.dead;

  /// Human-readable description of the pet's current mood.
  String get moodDescription {
    switch (state) {
      case PetState.happy:
        return 'Mutlu ve sağlıklı! 🎉';
      case PetState.hungry:
        return 'Acıkmaya başladı... 😟';
      case PetState.starving:
        return 'Çok zayıf düştü! 😰';
      case PetState.dead:
        return 'Pet öldü... 👻';
    }
  }

  /// Estimated days remaining before the pet dies at current rate.
  int get daysUntilPetDies {
    if (state == PetState.dead) return 0;
    return (health / healthPerDay).ceil();
  }

  // ──────────────────────────────────────────
  // Serialization (for SharedPreferences)
  // ──────────────────────────────────────────

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'health': health,
      'state': state.index,
      'lastCommitDate': lastCommitDate?.toIso8601String(),
      'lastCheckDate': lastCheckDate?.toIso8601String(),
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalCommits': totalCommits,
      'inactiveDays': inactiveDays,
      'wasRevived': wasRevived,
      'reviveCount': reviveCount,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PetModel.fromJson(Map<String, dynamic> json) {
    return PetModel(
      name: json['name'] as String? ?? 'Repet',
      health: json['health'] as int? ?? maxHealth,
      state: PetState.values[json['state'] as int? ?? 0],
      lastCommitDate: json['lastCommitDate'] != null
          ? DateTime.parse(json['lastCommitDate'] as String)
          : null,
      lastCheckDate: json['lastCheckDate'] != null
          ? DateTime.parse(json['lastCheckDate'] as String)
          : null,
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      totalCommits: json['totalCommits'] as int? ?? 0,
      inactiveDays: json['inactiveDays'] as int? ?? 0,
      wasRevived: json['wasRevived'] as bool? ?? false,
      reviveCount: json['reviveCount'] as int? ?? 0,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now().toUtc(),
    );
  }

  // ──────────────────────────────────────────
  // copyWith
  // ──────────────────────────────────────────

  PetModel copyWith({
    String? name,
    int? health,
    PetState? state,
    DateTime? lastCommitDate,
    DateTime? lastCheckDate,
    int? currentStreak,
    int? longestStreak,
    int? totalCommits,
    int? inactiveDays,
    bool? wasRevived,
    int? reviveCount,
    DateTime? createdAt,
  }) {
    return PetModel(
      name: name ?? this.name,
      health: health ?? this.health,
      state: state ?? this.state,
      lastCommitDate: lastCommitDate ?? this.lastCommitDate,
      lastCheckDate: lastCheckDate ?? this.lastCheckDate,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalCommits: totalCommits ?? this.totalCommits,
      inactiveDays: inactiveDays ?? this.inactiveDays,
      wasRevived: wasRevived ?? this.wasRevived,
      reviveCount: reviveCount ?? this.reviveCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() =>
      'PetModel(name: $name, health: $health, state: $state, '
      'streak: $currentStreak, inactive: $inactiveDays, commits: $totalCommits)';
}
