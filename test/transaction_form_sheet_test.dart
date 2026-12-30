import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/app/app.dart';
import 'package:budget_tracker/core/database/database_connection.dart';
import 'package:budget_tracker/core/security/session_storage.dart';
import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/core/widgets/transaction_list_item.dart';
import 'package:budget_tracker/features/auth/models/auth_controller.dart';
import 'package:budget_tracker/features/transactions/models/transaction_models.dart';
import 'package:budget_tracker/features/transactions/presentation/widgets/transaction_form_sheet.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  tearDown(() {
    TransactionCategories.clearCustomForTesting();
  });

  test('Expanded Income and Expense categories are complete and strictly separated', () {
    final incomeCats = TransactionCategories.forType(TransactionType.income);
    final expenseCats = TransactionCategories.forType(TransactionType.expense);

    const expectedNewIncome = [
      'Bonus',
      'Commission',
      'Business',
      'Side Hustle',
      'Gift',
      'Cashback',
      'Interest',
      'Rental',
    ];
    for (final cat in expectedNewIncome) {
      expect(incomeCats, contains(cat));
      expect(expenseCats, isNot(contains(cat)));
    }

    expect(expenseCats, contains('Shopping'));
    expect(incomeCats, isNot(contains('Shopping')));

    // Every built-in Income category maps to a real SVG asset path
    for (final cat in TransactionCategories.income.keys) {
      final path =
          TransactionCategories.svgAssetFor(cat, TransactionType.income);
      expect(path, isNotNull);
      expect(path, startsWith('assets/icons/income/'));
      expect(path, endsWith('.svg'));
    }
    // Every built-in Expense category maps to a real SVG asset path
    for (final cat in TransactionCategories.expense.keys) {
      final path =
          TransactionCategories.svgAssetFor(cat, TransactionType.expense);
      expect(path, isNotNull);
      expect(path, startsWith('assets/icons/expense/'));
      expect(path, endsWith('.svg'));
    }
    // Custom categories fall back to Material IconData (null SVG path)
    expect(
      TransactionCategories.svgAssetFor('My Custom', TransactionType.expense),
      isNull,
    );
  });

  test('Custom category validation enforces non-empty, uniqueness, and type isolation', () {
    expect(
      TransactionCategories.addCustom('   ', TransactionType.income),
      'Category name is required',
    );
    expect(
      TransactionCategories.addCustom('bonus', TransactionType.income),
      'This category already exists',
    );
    expect(
      TransactionCategories.addCustom('  Royalties  ', TransactionType.income),
      isNull,
    );
    expect(
      TransactionCategories.forType(TransactionType.income),
      contains('Royalties'),
    );
    expect(
      TransactionCategories.forType(TransactionType.expense),
      isNot(contains('Royalties')),
    );
    // Same name is allowed under the other transaction type
    expect(
      TransactionCategories.addCustom('Royalties', TransactionType.expense),
      isNull,
    );
  });

  testWidgets('Redesigned form renders cleanly across 4 mobile widths with no overflow',
      (WidgetTester tester) async {
    const sizes = [
      Size(360, 780),
      Size(375, 812),
      Size(390, 844),
      Size(430, 932),
    ];

    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: TransactionFormSheet(
              initialType: TransactionType.expense,
              onSave: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Expense'), findsOneWidget);
      expect(find.text('Income'), findsOneWidget);
      expect(find.text('CATEGORY'), findsOneWidget);
      expect(find.text('View all'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
      expect(find.text('LOGGED AT'), findsOneWidget);
      expect(find.text('IMAGE'), findsOneWidget);
      expect(find.text('Set as recurring expense'), findsOneWidget);
      expect(find.text('ACCOUNT'), findsOneWidget);
      expect(find.text('Save Expense'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }

    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('Switching Expense <-> Income updates labels and saves valid record',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    TransactionRecord? saved;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TransactionFormSheet(
            initialType: TransactionType.expense,
            onSave: (rec) => saved = rec,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Save Expense'), findsOneWidget);
    expect(find.text('Set as recurring expense'), findsOneWidget);

    // Switch to Income
    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(find.text('Save Income'), findsOneWidget);
    expect(find.text('Set as recurring income'), findsOneWidget);

    // Switch currency to USD via left currency selector
    await tester.tap(find.byTooltip('Switch currency (PHP)'));
    await tester.pumpAndSettle();

    // Enter amount and note
    await tester.enterText(find.byType(TextFormField).at(0), '250.50');
    await tester.enterText(find.byType(TextFormField).at(1), 'Design Retainer');
    await tester.tap(find.text('Save Income'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.type, TransactionType.income);
    expect(saved!.currency, AppCurrency.usd);
    expect(saved!.amount, 250.50);
    expect(saved!.title, 'Design Retainer');
  });

  testWidgets('+ Add Category dialog validates empty/duplicate and selects new category',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: TransactionFormSheet(
            initialType: TransactionType.expense,
            onSave: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open Add Category dialog
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add Category'), findsNWidgets(2)); // Title + button

    // Reject empty
    await tester.tap(find.widgetWithText(FilledButton, 'Add Category'));
    await tester.pumpAndSettle();
    expect(find.text('Category name is required'), findsOneWidget);

    // Reject duplicate (case-insensitive)
    await tester.enterText(find.byType(TextField).last, 'shopping');
    await tester.tap(find.widgetWithText(FilledButton, 'Add Category'));
    await tester.pumpAndSettle();
    expect(find.text('This category already exists'), findsOneWidget);

    // Add valid custom category
    await tester.enterText(find.byType(TextField).last, 'Pets');
    await tester.tap(find.widgetWithText(FilledButton, 'Add Category'));
    await tester.pumpAndSettle();
    expect(find.text('Pets'), findsOneWidget);
    expect(
      TransactionCategories.forType(TransactionType.expense),
      contains('Pets'),
    );
    expect(
      TransactionCategories.forType(TransactionType.income),
      isNot(contains('Pets')),
    );
  });

  testWidgets('Home Quick Add buttons open shared TransactionFormSheet with right type preselected',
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

    // Scroll to Home Quick Add buttons below TotalBalanceCard
    final homeScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Add Expense'),
      250,
      scrollable: homeScroll,
    );
    await tester.pumpAndSettle();

    // Home -> Add Expense
    await tester.tap(find.text('Add Expense'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormSheet), findsOneWidget);
    expect(find.text('Save Expense'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Home -> Add Income
    await tester.tap(find.text('Add Income'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionFormSheet), findsOneWidget);
    expect(find.text('Save Income'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('Validation blocks empty save and account selector switches account',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: TransactionFormSheet(
            initialType: TransactionType.expense,
            onSave: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount greater than 0'), findsOneWidget);

    // Open account selector in sticky footer
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GCash'));
    await tester.pumpAndSettle();
    expect(find.text('GCash'), findsOneWidget);
  });
}
