import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/pet_model.dart';
import '../services/storage_service.dart';

// ─────────────────────────────────────────────
// Pet State
// ─────────────────────────────────────────────

/// Wraps the PetModel with loading/error metadata for the UI.
class PetState {
  final PetModel? pet;
  final bool isLoading;
  final String? errorMessage;

  const PetState({
    this.pet,
    this.isLoading = false,
    this.errorMessage,
  });

  const PetState.initial()
      : pet = null,
        isLoading = true,
        errorMessage = null;

  PetState copyWith({
    PetModel? pet,
    bool? isLoading,
    String? errorMessage,
  }) {
    return PetState(
      pet: pet ?? this.pet,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

// ─────────────────────────────────────────────
// Pet Notifier (Riverpod 3.x Notifier)
// ─────────────────────────────────────────────

class PetNotifier extends Notifier<PetState> {
  late final StorageService _storage;

  @override
  PetState build() {
    _storage = StorageService();
    // Schedule async load after build returns
    Future.microtask(() => _loadPet());
    return const PetState.initial();
  }

  // ── Initialization ──

  /// Loads saved pet data from SharedPreferences on startup.
  Future<void> _loadPet() async {
    try {
      final savedPet = _storage.loadPet();

      if (savedPet == null) {
        // No pet exists yet — will be created after onboarding
        state = const PetState(isLoading: false);
        return;
      }

      // Recalculate health based on time elapsed since last check
      final recalculated = savedPet.recalculateFromLastCommit();
      await _storage.savePet(recalculated);

      state = PetState(pet: recalculated, isLoading: false);
    } catch (e) {
      state = PetState(
        isLoading: false,
        errorMessage: 'Pet verisi yüklenemedi: $e',
      );
    }
  }

  // ── Pet Creation ──

  /// Creates a new pet (called after onboarding).
  Future<void> createPet({String name = 'Repet'}) async {
    final newPet = PetModel.newPet(name: name);
    await _storage.savePet(newPet);
    state = PetState(pet: newPet);
  }

  // ── Health Updates ──

  /// Called after a successful GitHub API check with activity detected.
  ///
  /// Resets health to max, updates streak and commit count.
  Future<void> onCommitDetected({
    required int commitCount,
    required DateTime commitDate,
  }) async {
    final currentPet = state.pet;
    if (currentPet == null) return;

    final updatedPet = currentPet.onCommitDetected(
      newCommits: commitCount,
      commitDate: commitDate,
    );

    await _storage.savePet(updatedPet);
    state = state.copyWith(pet: updatedPet);
  }

  /// Called after an API check finds no recent activity.
  ///
  /// Respects weekend/vacation modes — skips penalty if applicable.
  Future<void> onNoActivity() async {
    final currentPet = state.pet;
    if (currentPet == null) return;

    // Don't penalize if today should be skipped
    if (_storage.shouldSkipToday()) return;

    final updatedPet = currentPet.onNoActivity();
    await _storage.savePet(updatedPet);
    state = state.copyWith(pet: updatedPet);
  }

  /// Recalculates pet health from the last known commit date.
  ///
  /// Useful when the app is opened after being closed for days.
  Future<void> recalculateHealth() async {
    final currentPet = state.pet;
    if (currentPet == null) return;

    final recalculated = currentPet.recalculateFromLastCommit();
    await _storage.savePet(recalculated);
    state = state.copyWith(pet: recalculated);
  }

  /// Manually updates the full pet model (e.g. after complex operations).
  Future<void> updatePet(PetModel pet) async {
    await _storage.savePet(pet);
    state = state.copyWith(pet: pet);
  }

  /// Resets the pet entirely (creates a fresh pet).
  Future<void> resetPet({String name = 'Repet'}) async {
    await _storage.clearPet();
    await createPet(name: name);
  }
}

// ─────────────────────────────────────────────
// Provider
// ─────────────────────────────────────────────

final petProvider = NotifierProvider<PetNotifier, PetState>(
  PetNotifier.new,
);
