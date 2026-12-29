import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/app/app.dart';
import 'package:budget_tracker/app/app_preferences.dart';
import 'package:budget_tracker/app/app_shell.dart';
import 'package:budget_tracker/core/database/database_connection.dart';
import 'package:budget_tracker/core/security/session_storage.dart';
import 'package:budget_tracker/core/theme/app_colors.dart';
import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/theme/appearance_settings.dart';
import 'package:budget_tracker/features/auth/models/auth_controller.dart';
import 'package:budget_tracker/features/reports/presentation/reports_screen.dart';
import 'package:budget_tracker/features/settings/presentation/settings_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('Floating nav order puts + at far right with clean header at 360x780 and 375x812',
      (WidgetTester tester) async {
    for (final size in const [Size(360, 780), Size(375, 812)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      final testDb =
          DatabaseConnection.openWithExecutor(NativeDatabase.memory());
      addTearDown(testDb.close);

      await tester.pumpWidget(
        BudgetTrackerApp(
          key: ValueKey(size.toString()),
          initialAuthState: AuthFlowState.authenticated,
          database: testDb,
          sessionStorage: InMemorySessionStorage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('Budget'), findsOneWidget);
      expect(find.text('Debt'), findsOneWidget);
      expect(find.text('Utang List'), findsNothing);
      expect(find.byTooltip('Add actions'), findsOneWidget);

      // Verify strict left-to-right order: Home < Transactions < Budget < Debt < +
      final homeX = tester.getCenter(find.text('Home')).dx;
      final txX = tester.getCenter(find.text('Transactions')).dx;
      final budgetX = tester.getCenter(find.text('Budget')).dx;
      final debtX = tester.getCenter(find.text('Debt')).dx;
      final addX = tester.getCenter(find.byTooltip('Add actions')).dx;

      expect(homeX, lessThan(txX));
      expect(txX, lessThan(budgetX));
      expect(budgetX, lessThan(debtX));
      expect(debtX, lessThan(addX));

      // Header cleanup: only Settings gear remains (no eye or theme toggle)
      expect(find.byTooltip('Open settings'), findsWidgets);
      expect(find.byTooltip('Hide amounts'), findsNothing);
      expect(find.byTooltip('Reveal amounts'), findsNothing);
      expect(find.byTooltip('Toggle theme'), findsNothing);
      expect(find.byTooltip('Switch to dark theme'), findsNothing);
      expect(find.byTooltip('Switch to light theme'), findsNothing);
      expect(tester.takeException(), isNull);
    }

    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('+ popover opens, shows 4 actions, dismisses on backdrop tap and back button',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialAuthState: AuthFlowState.authenticated,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    // Open popover
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    expect(find.text('Income'), findsOneWidget);
    expect(find.text('Expense'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Scan Receipt'), findsOneWidget);
    expect(find.text('Camera/OCR coming soon'), findsOneWidget);

    // Dismiss via backdrop tap
    await tester.tapAt(const Offset(24, 120));
    await tester.pumpAndSettle();
    expect(find.text('Scan Receipt'), findsNothing);

    // Reopen and dismiss via Android back button
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    expect(find.text('Scan Receipt'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Scan Receipt'), findsNothing);
  });

  testWidgets('+ popover routes to Income form, Expense form, Scan Receipt notice, Reports, and gear opens Settings',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialAuthState: AuthFlowState.authenticated,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    // Income
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Income').last);
    await tester.pumpAndSettle();
    expect(find.text('Add Transaction'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Expense
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expense').last);
    await tester.pumpAndSettle();
    expect(find.text('Add Transaction'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Scan Receipt -> honest notice
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scan Receipt'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Camera/OCR receipt scanning is not yet implemented'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Reports -> IndexedStack index 4
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports').last);
    await tester.pumpAndSettle();
    expect(find.byType(ReportsScreen), findsOneWidget);
    expect(find.text('Period Summary (PHP)'), findsOneWidget);

    // Settings gear -> IndexedStack index 5
    await tester.tap(find.byTooltip('Open settings').first);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('Floating nav respects AMOLED theme, custom accent, and reduced motion',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final prefs = AppPreferencesController(
      initialAppearance: AppearanceSettings(
        themeMode: AppThemeMode.amoled,
        accentColorHex: '#39966B',
      ),
    );
    addTearDown(prefs.dispose);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 780),
          disableAnimations: true,
        ),
        child: MaterialApp(
          theme: AppTheme.light(appearance: prefs.appearance),
          darkTheme: AppTheme.dark(appearance: prefs.appearance),
          themeMode: prefs.themeMode,
          home: AppShell(preferences: prefs),
        ),
      ),
    );
    await tester.pump();

    final context = tester.element(find.byType(AppShell));
    expect(context.appColors.background, const Color(0xFF000000));

    // Reduced motion: popover opens immediately on a single pump
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pump();
    expect(find.text('Scan Receipt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
