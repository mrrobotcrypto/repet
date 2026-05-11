import 'package:flutter/material.dart';

enum EvolutionStage { larva, awake, mature, legend }

enum PetState { happy, hungry, starving, dead }

class PetModel {
  final double health;
  final int currentStreak;
  final int longestStreak;
  final int totalCommits;
  final int reviveCount;
  final DateTime createdAt;
  final DateTime? lastCheckDate;
  final DateTime? lastStreakUpdate;
  final int inactiveDays;

  const PetModel({
    this.health = 100,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.totalCommits = 0,
    this.reviveCount = 0,
    required this.createdAt,
    this.lastCheckDate,
    this.lastStreakUpdate,
    this.inactiveDays = 0,
  });

  factory PetModel.newPet({String name = 'Bit'}) {
    return PetModel(
      createdAt: DateTime.now().toUtc(),
      lastCheckDate: DateTime.now().toUtc(),
      lastStreakUpdate: null,
    );
  }

  PetState get state {
    if (health <= 0) return PetState.dead;
    if (health <= 30) return PetState.starving;
    if (health <= 70) return PetState.hungry;
    return PetState.happy;
  }

  EvolutionStage get evolution {
    if (state == PetState.dead) return EvolutionStage.larva;
    if (currentStreak >= 90) return EvolutionStage.legend;
    if (currentStreak >= 30) return EvolutionStage.mature;
    if (currentStreak >= 7) return EvolutionStage.awake;
    return EvolutionStage.larva;
  }

  // --- Architecture Logic (The Building Part) ---
  
  int get architectureLevel => (totalCommits / 50).floor().clamp(0, 10);

  String get architectureRank {
    if (totalCommits < 50) return 'Kernel (Çekirdek)';
    if (totalCommits < 200) return 'Circuit (Devre)';
    if (totalCommits < 500) return 'Architecture (Mimari)';
    if (totalCommits < 1000) return 'Infrastructure (Altyapı)';
    return 'The Singularity (Tekillik)';
  }

  double get architectureProgress => (totalCommits % 50) / 50.0;

  String get evolutionTitle {
    switch (evolution) {
      case EvolutionStage.larva: return 'Larva (0)';
      case EvolutionStage.awake: return 'Uyanık (01)';
      case EvolutionStage.mature: return 'Olgun (Byte)';
      case EvolutionStage.legend: return 'Efsane (Varlık)';
    }
  }

  double get healthPercentage => (health / 100).clamp(0, 1.0);

  String get moodDescription {
    if (state == PetState.dead) return 'Bit söndü.. (0)';
    switch (evolution) {
      case EvolutionStage.larva: return 'Küçük bir veri parçası..';
      case EvolutionStage.awake: return 'Işık saçmaya başladı!';
      case EvolutionStage.mature: return 'Gerçek bir varlığa dönüşüyor.';
      case EvolutionStage.legend: return 'Dijital evrenin hakimi!';
    }
  }

  PetModel onCommitDetected({
    required int newCommits,
    required DateTime commitDate,
  }) {
    final now = DateTime.now().toUtc();
    bool shouldIncrementStreak = false;
    
    if (lastStreakUpdate == null) {
      shouldIncrementStreak = true;
    } else {
      final lastUpdate = lastStreakUpdate!.toLocal();
      final currentLocalNow = now.toLocal();
      if (currentLocalNow.year > lastUpdate.year ||
          currentLocalNow.month > lastUpdate.month ||
          currentLocalNow.day > lastUpdate.day) {
        shouldIncrementStreak = true;
      }
    }

    final newStreak = shouldIncrementStreak ? currentStreak + 1 : currentStreak;

    return copyWith(
      health: 100,
      currentStreak: newStreak,
      longestStreak: newStreak > longestStreak ? newStreak : longestStreak,
      totalCommits: totalCommits + newCommits,
      lastCheckDate: now,
      lastStreakUpdate: shouldIncrementStreak ? now : lastStreakUpdate,
    );
  }

  PetModel onNoActivity() {
    if (state == PetState.dead) return this;
    final newHealth = (health - 20).clamp(0.0, 100.0);
    return copyWith(
      health: newHealth,
      currentStreak: newHealth <= 0 ? 0 : currentStreak,
      lastCheckDate: DateTime.now().toUtc(),
    );
  }

  PetModel revive() {
    return copyWith(
      health: 100,
      reviveCount: reviveCount + 1,
      currentStreak: 0,
      lastCheckDate: DateTime.now().toUtc(),
      lastStreakUpdate: DateTime.now().toUtc(),
    );
  }

  PetModel recalculateFromLastCommit() {
    if (lastCheckDate == null || state == PetState.dead) return this;
    final now = DateTime.now().toUtc();
    final difference = now.difference(lastCheckDate!);
    final daysPassed = difference.inDays;
    if (daysPassed <= 0) return this;
    final penalty = daysPassed * 20.0;
    final newHealth = (health - penalty).clamp(0.0, 100.0);
    return copyWith(
      health: newHealth,
      currentStreak: newHealth <= 0 ? 0 : currentStreak,
      lastCheckDate: now,
    );
  }

  PetModel copyWith({
    double? health,
    int? currentStreak,
    int? longestStreak,
    int? totalCommits,
    int? reviveCount,
    DateTime? createdAt,
    DateTime? lastCheckDate,
    DateTime? lastStreakUpdate,
    int? inactiveDays,
  }) {
    return PetModel(
      health: health ?? this.health,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalCommits: totalCommits ?? this.totalCommits,
      reviveCount: reviveCount ?? this.reviveCount,
      createdAt: createdAt ?? this.createdAt,
      lastCheckDate: lastCheckDate ?? this.lastCheckDate,
      lastStreakUpdate: lastStreakUpdate ?? this.lastStreakUpdate,
      inactiveDays: inactiveDays ?? this.inactiveDays,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'health': health,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalCommits': totalCommits,
      'reviveCount': reviveCount,
      'createdAt': createdAt.toIso8601String(),
      'lastCheckDate': lastCheckDate?.toIso8601String(),
      'lastStreakUpdate': lastStreakUpdate?.toIso8601String(),
      'inactiveDays': inactiveDays,
    };
  }

  factory PetModel.fromJson(Map<String, dynamic> json) {
    return PetModel(
      health: (json['health'] as num?)?.toDouble() ?? 100.0,
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      totalCommits: json['totalCommits'] as int? ?? 0,
      reviveCount: json['reviveCount'] as int? ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastCheckDate: json['lastCheckDate'] != null 
          ? DateTime.parse(json['lastCheckDate'] as String) 
          : null,
      lastStreakUpdate: json['lastStreakUpdate'] != null 
          ? DateTime.parse(json['lastStreakUpdate'] as String) 
          : null,
      inactiveDays: json['inactiveDays'] as int? ?? 0,
    );
  }
}
