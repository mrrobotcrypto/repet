import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/activity_model.dart';
import '../models/pet_model.dart';

/// Handles all local persistence via SharedPreferences.
///
/// Stores:
/// - GitHub username
/// - Pet state (health, streak, death status, etc.)
/// - Last activity summary
/// - Weekend mode & vacation mode settings
/// - Onboarding completion flag
class StorageService {
  // ── Singleton ──
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  SharedPreferences? _prefs;

  // ── Storage Keys ──
  static const String _keyUsername = 'github_username';
  static const String _keyPetData = 'pet_data';
  static const String _keyLastActivity = 'last_activity';
  static const String _keyOnboardingDone = 'onboarding_done';
  static const String _keyWeekendMode = 'weekend_mode';
  static const String _keyVacationMode = 'vacation_mode';
  static const String _keyVacationStart = 'vacation_start';
  static const String _keyVacationDaysUsed = 'vacation_days_used_this_month';
  static const String _keyVacationMonth = 'vacation_month';
  static const String _keyNotificationsEnabled = 'notifications_enabled';
  static const String _keyCheckFrequency = 'check_frequency';

  // ──────────────────────────────────────────
  // Initialization
  // ──────────────────────────────────────────

  /// Must be called once before using any other method (e.g. in main()).
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Returns the SharedPreferences instance, throwing if not initialized.
  SharedPreferences get _store {
    if (_prefs == null) {
      throw StateError(
        'StorageService has not been initialized. Call init() first.',
      );
    }
    return _prefs!;
  }

  // ──────────────────────────────────────────
  // GitHub Username
  // ──────────────────────────────────────────

  /// Saves the GitHub username.
  Future<void> saveUsername(String username) async {
    await _store.setString(_keyUsername, username.trim());
  }

  /// Returns the saved GitHub username, or null if not set.
  String? getUsername() {
    return _store.getString(_keyUsername);
  }

  /// Clears the saved username (e.g. on logout).
  Future<void> clearUsername() async {
    await _store.remove(_keyUsername);
  }

  // ──────────────────────────────────────────
  // Pet Data
  // ──────────────────────────────────────────

  /// Saves the current pet state as JSON.
  Future<void> savePet(PetModel pet) async {
    final json = jsonEncode(pet.toJson());
    await _store.setString(_keyPetData, json);
  }

  /// Loads the saved pet state, or null if no pet exists yet.
  PetModel? loadPet() {
    final jsonStr = _store.getString(_keyPetData);
    if (jsonStr == null) return null;

    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return PetModel.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  /// Clears saved pet data (full reset).
  Future<void> clearPet() async {
    await _store.remove(_keyPetData);
  }

  // ──────────────────────────────────────────
  // Activity Summary
  // ──────────────────────────────────────────

  /// Saves the latest activity summary as JSON.
  Future<void> saveActivitySummary(ActivitySummary summary) async {
    final json = jsonEncode(summary.toJson());
    await _store.setString(_keyLastActivity, json);
  }

  /// Loads the last saved activity summary, or null if none exists.
  ActivitySummary? loadActivitySummary() {
    final jsonStr = _store.getString(_keyLastActivity);
    if (jsonStr == null) return null;

    try {
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      return ActivitySummary.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  // ──────────────────────────────────────────
  // Onboarding
  // ──────────────────────────────────────────

  /// Marks onboarding as completed.
  Future<void> setOnboardingDone() async {
    await _store.setBool(_keyOnboardingDone, true);
  }

  /// Whether onboarding has been completed.
  bool isOnboardingDone() {
    return _store.getBool(_keyOnboardingDone) ?? false;
  }

  // ──────────────────────────────────────────
  // Weekend Mode
  // ──────────────────────────────────────────

  /// Enables/disables weekend mode (Saturday & Sunday don't count as inactive).
  Future<void> setWeekendMode(bool enabled) async {
    await _store.setBool(_keyWeekendMode, enabled);
  }

  /// Whether weekend mode is enabled.
  bool isWeekendModeEnabled() {
    return _store.getBool(_keyWeekendMode) ?? false;
  }

  // ──────────────────────────────────────────
  // Vacation Mode
  // ──────────────────────────────────────────

  /// Activates vacation mode starting from now.
  Future<void> startVacation() async {
    final now = DateTime.now().toUtc();
    await _store.setBool(_keyVacationMode, true);
    await _store.setString(_keyVacationStart, now.toIso8601String());

    // Track monthly usage (max 2 times per month, 3 days each)
    final currentMonth = '${now.year}-${now.month}';
    final savedMonth = _store.getString(_keyVacationMonth);
    int usedDays = _store.getInt(_keyVacationDaysUsed) ?? 0;

    if (savedMonth != currentMonth) {
      // New month → reset counter
      usedDays = 0;
      await _store.setString(_keyVacationMonth, currentMonth);
    }

    await _store.setInt(_keyVacationDaysUsed, usedDays + 1);
  }

  /// Deactivates vacation mode.
  Future<void> endVacation() async {
    await _store.setBool(_keyVacationMode, false);
    await _store.remove(_keyVacationStart);
  }

  /// Whether vacation mode is currently active.
  bool isVacationModeActive() {
    if (!(_store.getBool(_keyVacationMode) ?? false)) return false;

    // Auto-expire after 3 days
    final startStr = _store.getString(_keyVacationStart);
    if (startStr == null) return false;

    final start = DateTime.tryParse(startStr);
    if (start == null) return false;

    final elapsed = DateTime.now().toUtc().difference(start).inDays;
    if (elapsed >= 3) {
      // Vacation expired — clean up asynchronously
      endVacation();
      return false;
    }

    return true;
  }

  /// How many vacation days have been used this month.
  int vacationDaysUsedThisMonth() {
    final currentMonth =
        '${DateTime.now().year}-${DateTime.now().month}';
    final savedMonth = _store.getString(_keyVacationMonth);
    if (savedMonth != currentMonth) return 0;
    return _store.getInt(_keyVacationDaysUsed) ?? 0;
  }

  /// Whether the user can still start a new vacation this month (max 2).
  bool canStartVacation() {
    return vacationDaysUsedThisMonth() < 2;
  }

  /// Remaining vacation days for this session (0 if not on vacation).
  int get remainingVacationDays {
    if (!isVacationModeActive()) return 0;

    final startStr = _store.getString(_keyVacationStart);
    if (startStr == null) return 0;

    final start = DateTime.tryParse(startStr);
    if (start == null) return 0;

    final elapsed = DateTime.now().toUtc().difference(start).inDays;
    return (3 - elapsed).clamp(0, 3);
  }

  // ──────────────────────────────────────────
  // Notifications
  // ──────────────────────────────────────────

  Future<void> setNotificationsEnabled(bool enabled) async {
    await _store.setBool(_keyNotificationsEnabled, enabled);
  }

  bool isNotificationsEnabled() {
    return _store.getBool(_keyNotificationsEnabled) ?? true;
  }

  Future<void> setCheckFrequency(int hours) async {
    await _store.setInt(_keyCheckFrequency, hours);
  }

  int getCheckFrequency() {
    return _store.getInt(_keyCheckFrequency) ?? 6;
  }

  // ──────────────────────────────────────────
  // Skip Day Logic (Weekend + Vacation)
  // ──────────────────────────────────────────

  /// Whether today should be skipped for inactivity penalty.
  ///
  /// Returns true if:
  /// - Weekend mode is on AND today is Saturday or Sunday
  /// - Vacation mode is currently active
  bool shouldSkipToday() {
    // Vacation takes priority
    if (isVacationModeActive()) return true;

    // Weekend check
    if (isWeekendModeEnabled()) {
      final weekday = DateTime.now().weekday;
      // DateTime.saturday = 6, DateTime.sunday = 7
      if (weekday == DateTime.saturday || weekday == DateTime.sunday) {
        return true;
      }
    }

    return false;
  }

  // ──────────────────────────────────────────
  // Full Reset
  // ──────────────────────────────────────────

  /// Clears ALL stored data (nuclear option).
  Future<void> clearAll() async {
    await _store.clear();
  }
}
