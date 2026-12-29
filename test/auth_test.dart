import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budget_tracker/app/app_preferences.dart';
import 'package:budget_tracker/core/database/app_database.dart';
import 'package:budget_tracker/core/database/database_connection.dart';
import 'package:budget_tracker/core/database/repositories/budget_tracker_repository.dart';
import 'package:budget_tracker/core/security/password_hasher.dart';
import 'package:budget_tracker/core/security/session_storage.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/features/auth/models/auth_controller.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late BudgetTrackerRepository repo;
  late InMemorySessionStorage sessionStorage;
  late PasswordHasher hasher;
  late AppPreferencesController preferences;
  late AuthController auth;

  setUp(() {
    db = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    repo = BudgetTrackerRepository(db);
    sessionStorage = InMemorySessionStorage();
    // Use lower iterations in unit tests for fast deterministic execution.
    hasher = PasswordHasher(iterations: 1000);
    preferences = AppPreferencesController();
    auth = AuthController(
      repository: repo,
      sessionStorage: sessionStorage,
      passwordHasher: hasher,
    );
  });

  tearDown(() async {
    auth.dispose();
    preferences.dispose();
    await db.close();
  });

  test('PasswordHasher generates unique salts and verifies passwords', () async {
    final hash1 = await hasher.hash('StrongPass123!');
    final hash2 = await hasher.hash('StrongPass123!');

    expect(hash1, isNot(equals(hash2)));
    expect(hash1.contains('StrongPass123!'), isFalse);
    expect(await hasher.verify('StrongPass123!', hash1), isTrue);
    expect(await hasher.verify('WrongPass!', hash1), isFalse);
  });

  test('Local registration, duplicate email rejection, login, and logout work',
      () async {
    final reg1 = await auth.register(
      fullName: 'Alex Rivera',
      email: 'Alex@Example.com',
      password: 'password123',
      preferences: preferences,
    );
    expect(reg1.ok, isTrue);
    expect(auth.state, AuthFlowState.onboarding);

    // Duplicate email (case-insensitive) is rejected
    final regDup = await auth.register(
      fullName: 'Another Alex',
      email: 'alex@example.com',
      password: 'password456',
      preferences: preferences,
    );
    expect(regDup.ok, isFalse);
    expect(regDup.errorMessage, contains('already exists'));

    // Complete onboarding -> persists preferences & onboardingCompleted = true
    preferences.setDefaultCurrency(AppCurrency.usd);
    preferences.setThemeMode(ThemeMode.dark);
    preferences.setHideAmounts(true);
    await auth.completeOnboarding(preferences);
    expect(auth.state, AuthFlowState.authenticated);

    // Logout clears session
    await auth.logout(preferences);
    expect(auth.state, AuthFlowState.unauthenticated);
    expect(await sessionStorage.readActiveUserId(), isNull);

    // Wrong password rejected with generic message
    final badLogin = await auth.login(
      email: 'alex@example.com',
      password: 'wrongpassword',
      rememberMe: true,
      preferences: preferences,
    );
    expect(badLogin.ok, isFalse);
    expect(badLogin.errorMessage, 'Invalid email or password.');

    // Unknown email also returns the same generic message
    final unknownLogin = await auth.login(
      email: 'nobody@example.com',
      password: 'password123',
      rememberMe: true,
      preferences: preferences,
    );
    expect(unknownLogin.ok, isFalse);
    expect(unknownLogin.errorMessage, 'Invalid email or password.');

    // Valid returning login skips onboarding & restores preferences
    final goodLogin = await auth.login(
      email: 'alex@example.com',
      password: 'password123',
      rememberMe: true,
      preferences: preferences,
    );
    expect(goodLogin.ok, isTrue);
    expect(auth.state, AuthFlowState.authenticated);
    expect(preferences.defaultCurrency, AppCurrency.usd);
    expect(preferences.themeMode, ThemeMode.dark);
    expect(preferences.hideAmounts, isTrue);
  });

  test('Session persists across app restart and handles invalid stored user safely',
      () async {
    await auth.register(
      fullName: 'Alex Rivera',
      email: 'alex@example.com',
      password: 'password123',
      preferences: preferences,
    );
    await auth.completeOnboarding(preferences);

    // Simulate app restart with new controllers reading same DB & SessionStorage
    final prefs2 = AppPreferencesController();
    final auth2 = AuthController(
      repository: repo,
      sessionStorage: sessionStorage,
      passwordHasher: hasher,
      initialState: AuthFlowState.initializing,
    );
    await auth2.restoreSession(prefs2);

    expect(auth2.state, AuthFlowState.authenticated);
    expect(auth2.activeUser?.email, 'alex@example.com');

    // Simulate deleted/invalid user ID in secure storage
    await sessionStorage.writeActiveUserId(99999);
    await auth2.restoreSession(prefs2);
    expect(auth2.state, AuthFlowState.unauthenticated);
    expect(await sessionStorage.readActiveUserId(), isNull);

    auth2.dispose();
    prefs2.dispose();
  });

  test('Switching between local profiles isolates profile & preference state',
      () async {
    await auth.register(
      fullName: 'User One',
      email: 'one@example.com',
      password: 'password123',
      preferences: preferences,
    );
    preferences.setDefaultCurrency(AppCurrency.php);
    await auth.completeOnboarding(preferences);
    final userOneId = auth.activeUserId!;

    await auth.register(
      fullName: 'User Two',
      email: 'two@example.com',
      password: 'password123',
      preferences: preferences,
    );
    preferences.setDefaultCurrency(AppCurrency.usd);
    preferences.setThemeMode(ThemeMode.dark);
    await auth.completeOnboarding(preferences);

    expect(preferences.displayName, 'User Two');
    expect(preferences.defaultCurrency, AppCurrency.usd);
    expect(preferences.themeMode, ThemeMode.dark);

    // Switch back to User One
    final switched = await auth.switchProfile(
      targetUserId: userOneId,
      preferences: preferences,
    );
    expect(switched.ok, isTrue);
    expect(preferences.displayName, 'User One');
    expect(preferences.defaultCurrency, AppCurrency.php);
    expect(preferences.themeMode, ThemeMode.light);
  });
}
