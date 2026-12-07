import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'app_preferences.dart';
import 'app_shell.dart';

class BudgetTrackerApp extends StatefulWidget {
  const BudgetTrackerApp({
    super.key,
    this.initialThemeMode = ThemeMode.light,
  });

  final ThemeMode initialThemeMode;

  @override
  State<BudgetTrackerApp> createState() => _BudgetTrackerAppState();
}

class _BudgetTrackerAppState extends State<BudgetTrackerApp> {
  late final AppPreferencesController _preferences = AppPreferencesController(
    initialThemeMode: widget.initialThemeMode,
  );

  @override
  void dispose() {
    _preferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _preferences,
      builder: (context, _) {
        return MaterialApp(
          title: 'Budget Tracker',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _preferences.themeMode,
          home: AppShell(preferences: _preferences),
        );
      },
    );
  }
}
