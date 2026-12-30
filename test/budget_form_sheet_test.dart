import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/features/budget/models/budget_models.dart';
import 'package:budget_tracker/features/budget/presentation/widgets/budget_form_sheet.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('BudgetFormSheet renders cleanly across mobile widths with custom SVG icons',
      (WidgetTester tester) async {
    const sizes = [Size(360, 780), Size(390, 844)];
    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: BudgetFormSheet(
              initialMonth: 12,
              initialYear: 2026,
              onSave: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Budget'), findsOneWidget);
      expect(find.text('CATEGORY'), findsOneWidget);
      expect(find.text('BUDGET PERIOD'), findsOneWidget);
      expect(find.text('Save Budget'), findsOneWidget);
      expect(find.byType(SvgPicture), findsWidgets);
      expect(tester.takeException(), isNull);
    }

    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('BudgetFormSheet validates, creates, and keeps PHP/USD separate',
      (WidgetTester tester) async {
    BudgetRecord? saved;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: BudgetFormSheet(
            initialMonth: 12,
            initialYear: 2026,
            onSave: (b) => saved = b,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Validation
    await tester.tap(find.text('Save Budget'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a monthly limit greater than 0'), findsOneWidget);
    expect(find.text('Please enter a budget name'), findsOneWidget);

    // Switch currency to USD & fill valid values
    await tester.tap(find.byTooltip('Switch currency (PHP)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '200');
    await tester.enterText(find.byType(TextFormField).at(1), 'Cloud Tools');
    await tester.tap(find.text('Save Budget'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.currency, AppCurrency.usd);
    expect(saved!.monthlyLimit, 200);
    expect(saved!.name, 'Cloud Tools');
    expect(saved!.month, 12);
    expect(saved!.year, 2026);
  });

  testWidgets('BudgetFormSheet pre-populates existing budget and shows Delete Budget',
      (WidgetTester tester) async {
    const existing = BudgetRecord(
      id: 'b-edit',
      name: 'Home Groceries',
      category: 'Groceries & Market',
      currency: AppCurrency.php,
      monthlyLimit: 12000,
      spent: 4500,
      month: 11,
      year: 2026,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: BudgetFormSheet(
            existing: existing,
            initialMonth: 12,
            initialYear: 2026,
            onSave: (_) {},
            onDelete: () async {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Budget'), findsOneWidget);
    expect(find.text('Home Groceries'), findsOneWidget);
    expect(find.text('12000'), findsOneWidget);
    expect(find.text('November'), findsOneWidget);
    expect(find.text('Update Budget'), findsOneWidget);
    expect(find.text('Delete Budget'), findsOneWidget);
  });
}
