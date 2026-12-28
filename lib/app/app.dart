import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/models/auth_controller.dart';
import '../features/auth/presentation/email_verification_screen.dart';
import '../features/auth/presentation/welcome_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import 'app_preferences.dart';
import 'app_shell.dart';

class BudgetTrackerApp extends StatefulWidget {
  const BudgetTrackerApp({
    super.key,
    this.initialThemeMode = ThemeMode.light,
    this.initialAuthState = AuthFlowState.unauthenticated,
    this.showStatePreview = false,
  });

  final ThemeMode? initialThemeMode;
  final AuthFlowState? initialAuthState;
  final bool showStatePreview;

  @override
  State<BudgetTrackerApp> createState() => _BudgetTrackerAppState();
}

class _BudgetTrackerAppState extends State<BudgetTrackerApp> {
  AppPreferencesController? _preferencesInstance;
  AuthController? _authInstance;

  AppPreferencesController get _preferences => _preferencesInstance ??=
      AppPreferencesController(
        initialThemeMode: widget.initialThemeMode ?? ThemeMode.light,
      );

  AuthController get _auth => _authInstance ??= AuthController(
        initialState: widget.initialAuthState ?? AuthFlowState.unauthenticated,
      );

  @override
  void dispose() {
    _preferencesInstance?.dispose();
    _authInstance?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preferences = _preferences;
    final auth = _auth;

    return AnimatedBuilder(
      animation: Listenable.merge([preferences, auth]),
      builder: (context, _) {
        final home = switch (auth.state) {
          AuthFlowState.unauthenticated => WelcomeScreen(
              auth: auth,
              preferences: preferences,
            ),
          AuthFlowState.emailVerification =>
            EmailVerificationScreen(auth: auth),
          AuthFlowState.onboarding => OnboardingScreen(
              auth: auth,
              preferences: preferences,
            ),
          AuthFlowState.authenticated => AppShell(
              preferences: preferences,
              onLogout: auth.logout,
              showStatePreview: widget.showStatePreview,
            ),
        };

        return MaterialApp(
          title: 'Budget Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: preferences.themeMode,
          home: home,
        );
      },
    );
  }
}
