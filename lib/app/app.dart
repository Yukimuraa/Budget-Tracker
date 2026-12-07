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
  });

  final ThemeMode initialThemeMode;
  final AuthFlowState initialAuthState;

  @override
  State<BudgetTrackerApp> createState() => _BudgetTrackerAppState();
}

class _BudgetTrackerAppState extends State<BudgetTrackerApp> {
  late final AppPreferencesController _preferences = AppPreferencesController(
    initialThemeMode: widget.initialThemeMode,
  );
  late final AuthController _auth = AuthController(
    initialState: widget.initialAuthState,
  );

  @override
  void dispose() {
    _preferences.dispose();
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_preferences, _auth]),
      builder: (context, _) {
        final home = switch (_auth.state) {
          AuthFlowState.unauthenticated => WelcomeScreen(
              auth: _auth,
              preferences: _preferences,
            ),
          AuthFlowState.emailVerification =>
            EmailVerificationScreen(auth: _auth),
          AuthFlowState.onboarding => OnboardingScreen(
              auth: _auth,
              preferences: _preferences,
            ),
          AuthFlowState.authenticated => AppShell(
              preferences: _preferences,
              onLogout: _auth.logout,
            ),
        };

        return MaterialApp(
          title: 'Budget Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _preferences.themeMode,
          home: home,
        );
      },
    );
  }
}
