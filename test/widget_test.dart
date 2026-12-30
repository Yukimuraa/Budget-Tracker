import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/app/app.dart';
import 'package:budget_tracker/core/database/database_connection.dart';
import 'package:budget_tracker/core/security/password_hasher.dart';
import 'package:budget_tracker/core/security/session_storage.dart';
import 'package:budget_tracker/features/auth/models/auth_controller.dart';
import 'package:budget_tracker/features/budget/presentation/budget_screen.dart';
import 'package:budget_tracker/features/reports/presentation/reports_screen.dart';
import 'package:budget_tracker/features/settings/presentation/settings_screen.dart';
import 'package:budget_tracker/features/transactions/presentation/transactions_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  testWidgets('Dashboard renders separate PHP and USD totals and floating mobile nav',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialAuthState: AuthFlowState.authenticated,
        showStatePreview: true,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Good afternoon, Alex'), findsOneWidget);
    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Safe to Spend'), findsNothing);
    expect(find.text('PHP'), findsWidgets);
    expect(find.text('USD'), findsWidgets);

    // Floating mobile navigation: Home, Transactions, +, Budget, Debt
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
    expect(find.text('Debt'), findsOneWidget);
    expect(find.byTooltip('Add actions'), findsOneWidget);
    // Reports & Settings moved out of bottom bar
    expect(find.text('Utang List'), findsNothing);
    // Theme toggle & eye/hide-amounts removed from top bar; Settings gear present
    expect(find.byTooltip('Switch to dark theme'), findsNothing);
    expect(find.byTooltip('Switch to light theme'), findsNothing);
    expect(find.byTooltip('Hide amounts'), findsNothing);
    expect(find.byTooltip('Reveal amounts'), findsNothing);
    expect(find.byTooltip('Open settings'), findsWidgets);

    await tester.tap(find.text('USD').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Empty'));
    await tester.pumpAndSettle();
    expect(find.text('Your financial notebook is ready'), findsOneWidget);

    await tester.ensureVisible(find.text('Error'));
    await tester.tap(find.text('Error'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to load your data'), findsOneWidget);
  });

  testWidgets('Dark theme renders cleanly on compact mobile width',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialThemeMode: ThemeMode.dark,
        initialAuthState: AuthFlowState.authenticated,
        showStatePreview: true,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Safe to Spend'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Monthly Budget Overview'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Monthly Budget Overview'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Upcoming Debt Payments'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Upcoming Debt Payments'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Recent Transactions'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Recent Transactions'), findsOneWidget);
  });

  testWidgets('Transactions screen supports PHP/USD, filters, states, and form validation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialAuthState: AuthFlowState.authenticated,
        showStatePreview: true,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transactions').last);
    await tester.pumpAndSettle();

    expect(find.text('Filtered Summary'), findsOneWidget);
    final txScrollable = find
        .descendant(
          of: find.byType(TransactionsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Weekly Groceries — Landers'),
      250,
      scrollable: txScrollable,
    );
    expect(find.text('Weekly Groceries — Landers'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Freelance UI Consultation'),
      250,
      scrollable: txScrollable,
    );
    expect(find.text('Freelance UI Consultation'), findsOneWidget);

    // Scroll back to top to tap Add Transaction
    await tester.fling(txScrollable, const Offset(0, 600), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount greater than 0'), findsOneWidget);
    expect(find.text('Please enter a description'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Empty state
    await tester.tap(find.text('Empty').last);
    await tester.pumpAndSettle();
    expect(find.text('No transactions yet'), findsOneWidget);
  });

  testWidgets('Budget screen renders separate PHP/USD overview, exceeded state, and validation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialThemeMode: ThemeMode.dark,
        initialAuthState: AuthFlowState.authenticated,
        showStatePreview: true,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Budget').last);
    await tester.pumpAndSettle();

    expect(find.text('Monthly Budget Overview'), findsOneWidget);
    final budgetScrollable = find
        .descendant(
          of: find.byType(BudgetScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Exceeded'),
      250,
      scrollable: budgetScrollable,
    );
    expect(find.text('Exceeded'), findsOneWidget);

    // Scroll back to top to tap Add Budget
    await tester.fling(budgetScrollable, const Offset(0, 600), 1000);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Budget'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a budget name'), findsOneWidget);
    expect(find.text('Enter a monthly limit greater than 0'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Empty state
    await tester.tap(
      find.descendant(
        of: find.byType(BudgetScreen),
        matching: find.text('Empty'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No budgets for this month'), findsOneWidget);
  });

  testWidgets('Debt screen renders debts, details, and blocks over-payment',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialAuthState: AuthFlowState.authenticated,
        showStatePreview: true,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Debt').last);
    await tester.pumpAndSettle();

    expect(find.text('Remaining Balances'), findsOneWidget);
    expect(find.text('BPI Blue Mastercard (BPI)'), findsOneWidget);

    // Open debt details
    await tester.tap(find.text('BPI Blue Mastercard (BPI)'));
    await tester.pumpAndSettle();
    expect(find.text('Payment History'), findsOneWidget);

    // Open Add Payment and test exceeding remaining balance (8500)
    await tester.tap(find.text('Add Payment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '9000');
    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Payment cannot exceed remaining balance'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Empty state
    await tester.tap(find.text('Empty').last);
    await tester.pumpAndSettle();
    expect(find.text('No debts recorded'), findsOneWidget);
  });

  testWidgets('Reports screen supports PHP/USD separation, currency switch, and date filtering',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialAuthState: AuthFlowState.authenticated,
        showStatePreview: true,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Reports via floating + menu
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports').last);
    await tester.pumpAndSettle();

    // Default PHP report
    expect(find.text('Period Summary (PHP)'), findsOneWidget);
    expect(find.text('₱62,500.00'), findsOneWidget);

    // Switch to USD
    await tester.tap(
      find.descendant(
        of: find.byType(ReportsScreen),
        matching: find.text(r'$  USD'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Period Summary (USD)'), findsOneWidget);
    expect(find.text(r'$850.00'), findsOneWidget);

    // Date range filter updates totals
    await tester.tap(find.text('Full Month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Days 1–15').last);
    await tester.pumpAndSettle();
    expect(find.text(r'$442.00'), findsOneWidget);

    // Empty state
    await tester.tap(
      find.descendant(
        of: find.byType(ReportsScreen),
        matching: find.text('Empty'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No report data for this period'), findsOneWidget);
  });

  testWidgets('Settings switches theme immediately and shares privacy masking across screens',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialAuthState: AuthFlowState.authenticated,
        showStatePreview: true,
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open settings').first);
    await tester.pumpAndSettle();

    expect(find.text('Alex Rivera'), findsOneWidget);

    // Theme switching: Light -> Dark
    final settingsScroll = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Dark'),
      250,
      scrollable: settingsScroll,
    );
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final appWidget = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(appWidget.themeMode, ThemeMode.dark);

    // Enable Hide Financial Amounts in Settings
    await tester.scrollUntilVisible(
      find.text('Hide Financial Amounts'),
      250,
      scrollable: settingsScroll,
    );
    await tester.ensureVisible(find.text('Hide Financial Amounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hide Financial Amounts'));
    await tester.pumpAndSettle();

    // Verify Dashboard reflects shared privacy masking
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.text('₱ ••••••'), findsWidgets);

    // Verify Reports also reflects shared privacy masking (opened via + menu)
    await tester.tap(find.byTooltip('Add actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reports').last);
    await tester.pumpAndSettle();
    expect(find.text('₱ ••••••'), findsWidgets);
  });

  testWidgets('Welcome, Login validation, and Forgot Password flow work on 360x780',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
        passwordHasher: PasswordHasher(iterations: 1000),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Budget Tracker'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // Navigate to Login and test validation
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    final loginBtn = find.widgetWithText(FilledButton, 'Login');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();
    expect(find.text('Email address is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    // Navigate to Forgot Password -> honest offline explanation
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Offline Local Profiles'), findsOneWidget);
    await tester.ensureVisible(find.text('Back to Login'));
    await tester.tap(find.text('Back to Login'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Returning local user registers, logs out, and logs in from Welcome to Dashboard in dark theme',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);
    final storage = InMemorySessionStorage();
    final hasher = PasswordHasher(iterations: 1000);

    await tester.pumpWidget(
      BudgetTrackerApp(
        initialThemeMode: ThemeMode.dark,
        database: testDb,
        sessionStorage: storage,
        passwordHasher: hasher,
      ),
    );
    await tester.pumpAndSettle();

    // Register & complete onboarding first
    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Rivera');
    await tester.enterText(find.byType(TextFormField).at(1), 'alex@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tester.enterText(find.byType(TextFormField).at(3), 'secret123');
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Finish Setup'));
    await tester.pumpAndSettle();

    // Logout (via Settings gear in top bar)
    await tester.tap(find.byTooltip('Open settings').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Sign Out'),
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.drag(
      find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -140),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out').last);
    await tester.pumpAndSettle();

    // Returning login
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'alex@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    final loginBtn = find.widgetWithText(FilledButton, 'Login');
    await tester.ensureVisible(loginBtn);
    await tester.tap(loginBtn);
    await tester.pumpAndSettle();

    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('PHP'), findsWidgets);
    expect(find.text('USD'), findsWidgets);
  });

  testWidgets('Registration, Onboarding, Dashboard, and Logout flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final testDb = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    addTearDown(testDb.close);

    await tester.pumpWidget(
      BudgetTrackerApp(
        database: testDb,
        sessionStorage: InMemorySessionStorage(),
        passwordHasher: PasswordHasher(iterations: 1000),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    // Test password mismatch & terms validation
    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Rivera');
    await tester.enterText(find.byType(TextFormField).at(1), 'alex@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password123');
    await tester.enterText(find.byType(TextFormField).at(3), 'different123');
    final registerBtn = find.widgetWithText(FilledButton, 'Create Account');
    await tester.ensureVisible(registerBtn);
    await tester.tap(registerBtn);
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(
      find.text('Please accept the Terms and Conditions to continue.'),
      findsOneWidget,
    );

    // Fix confirmation & accept terms -> goes directly to Onboarding
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.ensureVisible(registerBtn);
    await tester.tap(registerBtn);
    await tester.pumpAndSettle();

    // Onboarding Step 1 (Profile) -> Step 2 (Currency)
    expect(find.text('Step 1 of 5'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 2: Currency -> select USD
    expect(find.text('Step 2 of 5'), findsOneWidget);
    await tester.tap(find.text(r'$  USD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 3: Appearance -> select Dark
    expect(find.text('Step 3 of 5'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 4: Financial preferences
    expect(find.text('Step 4 of 5'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Step 5: Completion -> Finish Setup -> Dashboard
    expect(find.text('Step 5 of 5'), findsOneWidget);
    await tester.tap(find.text('Finish Setup'));
    await tester.pumpAndSettle();
    expect(find.text('TOTAL BALANCE'), findsOneWidget);

    // Settings -> Sign Out -> back to Welcome screen
    await tester.tap(find.byTooltip('Open settings').first);
    await tester.pumpAndSettle();
    final settingsScroll = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Sign Out'),
      300,
      scrollable: settingsScroll,
    );
    await tester.drag(settingsScroll, const Offset(0, -140));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out').last);
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
