import 'package:flutter/material.dart';

import '../core/database/app_database.dart';
import '../core/database/database_connection.dart';
import '../core/database/repositories/budget_tracker_repository.dart';
import '../core/security/password_hasher.dart';
import '../core/security/session_storage.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/models/auth_controller.dart';
import '../features/auth/presentation/welcome_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import 'app_preferences.dart';
import 'app_shell.dart';

class BudgetTrackerApp extends StatefulWidget {
  const BudgetTrackerApp({
    super.key,
    this.initialThemeMode = ThemeMode.light,
    this.initialAuthState,
    this.showStatePreview = false,
    this.database,
    this.sessionStorage,
    this.passwordHasher,
  });

  final ThemeMode? initialThemeMode;
  final AuthFlowState? initialAuthState;
  final bool showStatePreview;
  final AppDatabase? database;
  final SessionStorage? sessionStorage;
  final PasswordHasher? passwordHasher;

  @override
  State<BudgetTrackerApp> createState() => _BudgetTrackerAppState();
}

class _BudgetTrackerAppState extends State<BudgetTrackerApp> {
  AppPreferencesController? _preferencesInstance;
  AuthController? _authInstance;
  AppDatabase? _ownedDatabase;
  bool _initialized = false;

  AppPreferencesController get _preferences => _preferencesInstance ??=
      AppPreferencesController(
        initialThemeMode: widget.initialThemeMode ?? ThemeMode.light,
      );

  @override
  void initState() {
    super.initState();
    if (widget.database != null && widget.initialAuthState != null) {
      final repo = BudgetTrackerRepository(widget.database!);
      _authInstance = AuthController(
        repository: repo,
        sessionStorage: widget.sessionStorage ?? InMemorySessionStorage(),
        passwordHasher: widget.passwordHasher,
        initialState: widget.initialAuthState!,
      );
      _initialized = true;
    } else {
      _bootstrap();
    }
  }

  Future<void> _bootstrap() async {
    AppDatabase db;
    if (widget.database != null) {
      db = widget.database!;
    } else {
      try {
        db = await DatabaseConnection.instance();
      } catch (_) {
        // Fallback if platform storage is unavailable (e.g. headless widget test)
        db = DatabaseConnection.openInMemory();
        _ownedDatabase = db;
      }
    }

    final repo = BudgetTrackerRepository(db);
    final storage = widget.sessionStorage ?? SecureSessionStorage();
    final initialAuth = widget.initialAuthState;

    final auth = AuthController(
      repository: repo,
      sessionStorage: storage,
      passwordHasher: widget.passwordHasher,
      initialState: initialAuth ?? AuthFlowState.initializing,
    );

    if (initialAuth == null) {
      await auth.restoreSession(_preferences);
    }

    if (!mounted) {
      auth.dispose();
      return;
    }

    setState(() {
      _authInstance = auth;
      _initialized = true;
    });
  }

  @override
  void dispose() {
    _preferencesInstance?.dispose();
    _authInstance?.dispose();
    _ownedDatabase?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = _preferences;
    final auth = _authInstance;

    if (!_initialized || auth == null) {
      return MaterialApp(
        title: 'Budget Tracker',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: preferences.themeMode,
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([preferences, auth]),
      builder: (context, _) {
        final home = switch (auth.state) {
          AuthFlowState.initializing => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          AuthFlowState.unauthenticated => WelcomeScreen(
              auth: auth,
              preferences: preferences,
            ),
          AuthFlowState.onboarding => OnboardingScreen(
              auth: auth,
              preferences: preferences,
            ),
          AuthFlowState.authenticated => AppShell(
              preferences: preferences,
              auth: auth,
              onLogout: () => auth.logout(preferences),
              showStatePreview: widget.showStatePreview,
            ),
        };

        return MaterialApp(
          title: 'Budget Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(appearance: preferences.appearance),
          darkTheme: AppTheme.dark(appearance: preferences.appearance),
          themeMode: preferences.themeMode,
          home: home,
        );
      },
    );
  }
}
