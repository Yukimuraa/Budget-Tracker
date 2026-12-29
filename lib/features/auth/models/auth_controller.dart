import 'package:flutter/material.dart';

import '../../../app/app_preferences.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/repositories/budget_tracker_repository.dart';
import '../../../core/security/password_hasher.dart';
import '../../../core/security/session_storage.dart';

enum AuthFlowState {
  initializing,
  unauthenticated,
  onboarding,
  authenticated,
}

class AuthActionResult {
  const AuthActionResult.success()
      : ok = true,
        errorMessage = null;

  const AuthActionResult.failure(this.errorMessage) : ok = false;

  final bool ok;
  final String? errorMessage;
}

/// Real local authentication and session manager backed by Drift + SQLite
/// and [SessionStorage] (Android Keystore / iOS Keychain in production).
class AuthController extends ChangeNotifier {
  AuthController({
    required BudgetTrackerRepository repository,
    required SessionStorage sessionStorage,
    PasswordHasher? passwordHasher,
    AuthFlowState initialState = AuthFlowState.unauthenticated,
  })  : _repository = repository,
        _sessionStorage = sessionStorage,
        _passwordHasher = passwordHasher ?? PasswordHasher(),
        _state = initialState;

  final BudgetTrackerRepository _repository;
  final SessionStorage _sessionStorage;
  final PasswordHasher _passwordHasher;

  AuthFlowState _state;
  User? _activeUser;

  AuthFlowState get state => _state;
  User? get activeUser => _activeUser;
  int? get activeUserId => _activeUser?.id;

  /// Restores the active local user session from secure storage.
  Future<void> restoreSession(AppPreferencesController preferences) async {
    final storedUserId = await _sessionStorage.readActiveUserId();
    if (storedUserId == null) {
      _clearMemorySession(preferences);
      _state = AuthFlowState.unauthenticated;
      notifyListeners();
      return;
    }

    final user = await _repository.getUserById(storedUserId);
    if (user == null || !user.isActive) {
      await _sessionStorage.clearActiveUserId();
      _clearMemorySession(preferences);
      _state = AuthFlowState.unauthenticated;
      notifyListeners();
      return;
    }

    _activateUser(user, preferences);
    _state = user.onboardingCompleted
        ? AuthFlowState.authenticated
        : AuthFlowState.onboarding;
    notifyListeners();
  }

  /// Registers a new local profile with a salted PBKDF2-HMAC-SHA256 hash.
  Future<AuthActionResult> register({
    required String fullName,
    required String email,
    required String password,
    required AppPreferencesController preferences,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = email.trim().toLowerCase();

    final existing = await _repository.getUserByEmail(cleanEmail);
    if (existing != null) {
      return const AuthActionResult.failure(
        'An account with this email already exists on this device.',
      );
    }

    final passwordHash = await _passwordHasher.hash(password);
    final userId = await _repository.createUser(
      displayName: cleanName,
      email: cleanEmail,
      passwordHash: passwordHash,
      onboardingCompleted: false,
      defaultCurrency: preferences.defaultCurrency,
      themeMode: preferences.appThemeMode.storageValue,
      accentColorHex: preferences.appearance.accentColorHex,
      safeToSpendColorMode:
          preferences.appearance.safeToSpendColorMode.storageValue,
      customSafeToSpendColorHex:
          preferences.appearance.customSafeToSpendColorHex,
      hideAmounts: preferences.hideAmounts,
      notificationsEnabled: preferences.notificationsEnabled,
    );

    final created = await _repository.getUserById(userId);
    if (created == null) {
      return const AuthActionResult.failure(
        'Unable to create local profile. Please try again.',
      );
    }

    await _sessionStorage.writeActiveUserId(created.id);
    _activateUser(created, preferences);
    _state = AuthFlowState.onboarding;
    notifyListeners();
    return const AuthActionResult.success();
  }

  /// Verifies local credentials against the stored PBKDF2 password hash.
  ///
  /// Uses a generic error message so it never leaks whether another local
  /// profile exists on the device.
  Future<AuthActionResult> login({
    required String email,
    required String password,
    required bool rememberMe,
    required AppPreferencesController preferences,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final user = await _repository.getUserByEmail(cleanEmail);
    if (user == null || !user.isActive || user.passwordHash.isEmpty) {
      return const AuthActionResult.failure('Invalid email or password.');
    }

    final verified = await _passwordHasher.verify(password, user.passwordHash);
    if (!verified) {
      return const AuthActionResult.failure('Invalid email or password.');
    }

    if (rememberMe) {
      await _sessionStorage.writeActiveUserId(user.id);
    } else {
      await _sessionStorage.clearActiveUserId();
    }

    _activateUser(user, preferences);
    _state = user.onboardingCompleted
        ? AuthFlowState.authenticated
        : AuthFlowState.onboarding;
    notifyListeners();
    return const AuthActionResult.success();
  }

  /// Persists onboarding selections and marks onboarding complete for the user.
  Future<void> completeOnboarding(AppPreferencesController preferences) async {
    final uid = _activeUser?.id;
    if (uid != null) {
      await _repository.updateUserPreferences(
        userId: uid,
        displayName: preferences.displayName,
        defaultCurrency: preferences.defaultCurrency,
        themeMode: preferences.appThemeMode.storageValue,
        accentColorHex: preferences.appearance.accentColorHex,
        safeToSpendColorMode:
            preferences.appearance.safeToSpendColorMode.storageValue,
        customSafeToSpendColorHex:
            preferences.appearance.customSafeToSpendColorHex,
        clearCustomSafeToSpendColor:
            preferences.appearance.customSafeToSpendColorHex == null,
        hideAmounts: preferences.hideAmounts,
        notificationsEnabled: preferences.notificationsEnabled,
        onboardingCompleted: true,
      );
      _activeUser = await _repository.getUserById(uid);
    }
    _state = AuthFlowState.authenticated;
    notifyListeners();
  }

  /// Lists active local profiles stored on this device.
  Future<List<User>> listLocalProfiles() => _repository.getActiveUsers();

  /// Switches the active session to another local profile on this device.
  Future<AuthActionResult> switchProfile({
    required int targetUserId,
    required AppPreferencesController preferences,
  }) async {
    final target = await _repository.getUserById(targetUserId);
    if (target == null || !target.isActive) {
      return const AuthActionResult.failure('Selected profile is unavailable.');
    }
    await _sessionStorage.writeActiveUserId(target.id);
    _activateUser(target, preferences);
    _state = target.onboardingCompleted
        ? AuthFlowState.authenticated
        : AuthFlowState.onboarding;
    notifyListeners();
    return const AuthActionResult.success();
  }

  Future<void> logout(AppPreferencesController preferences) async {
    await _sessionStorage.clearActiveUserId();
    _clearMemorySession(preferences);
    _state = AuthFlowState.unauthenticated;
    notifyListeners();
  }

  void _activateUser(User user, AppPreferencesController preferences) {
    _activeUser = user;
    preferences.attachPersistence(repository: _repository, userId: user.id);
    preferences.hydrateFromUser(
      displayName: user.displayName,
      email: user.email,
      defaultCurrency: user.defaultCurrency,
      themeModeName: user.themeMode,
      accentColorHex: user.accentColorHex,
      safeToSpendColorMode: user.safeToSpendColorMode,
      customSafeToSpendColorHex: user.customSafeToSpendColorHex,
      hideAmounts: user.hideAmounts,
      notificationsEnabled: user.notificationsEnabled,
    );
  }

  void _clearMemorySession(AppPreferencesController preferences) {
    _activeUser = null;
    preferences.attachPersistence(repository: _repository, userId: null);
  }
}
