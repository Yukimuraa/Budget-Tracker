import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/core/widgets/debt_card.dart';
import 'package:budget_tracker/features/utang/models/utang_models.dart';
import 'package:budget_tracker/features/utang/presentation/utang_screen.dart';
import 'package:budget_tracker/features/utang/presentation/widgets/debt_form_sheet.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('DebtFormSheet renders cleanly across mobile widths with no overflow',
      (WidgetTester tester) async {
    const sizes = [Size(360, 780), Size(390, 844)];
    for (final size in sizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: DebtFormSheet(
              referenceDate: DateTime(2026, 12, 30),
              onSave: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add Debt'), findsOneWidget);
      expect(find.text('DEBT TYPE'), findsOneWidget);
      expect(find.text('DATES'), findsOneWidget);
      expect(find.text('PAYMENT ARRANGEMENT'), findsOneWidget);
      expect(find.text('Save Debt'), findsOneWidget);
      expect(find.byType(SvgPicture), findsNWidgets(4));
      expect(tester.takeException(), isNull);
    }

    addTearDown(tester.view.resetPhysicalSize);
  });

  testWidgets('DebtFormSheet validates, switches currency, and saves valid DebtRecord',
      (WidgetTester tester) async {
    DebtRecord? saved;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: DebtFormSheet(
            referenceDate: DateTime(2026, 12, 30),
            onSave: (d) => saved = d,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Validation
    await tester.tap(find.text('Save Debt'));
    await tester.pumpAndSettle();
    expect(find.text('Enter an amount greater than 0'), findsOneWidget);
    expect(find.text('Please enter a debt name'), findsOneWidget);

    // Switch currency to USD and enter valid record
    await tester.tap(find.byTooltip('Switch currency (PHP)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '450');
    await tester.enterText(find.byType(TextFormField).at(1), 'Laptop Loan');
    await tester.tap(find.text('Save Debt'));
    await tester.pumpAndSettle();

    expect(saved, isNotNull);
    expect(saved!.currency, AppCurrency.usd);
    expect(saved!.originalAmount, 450);
    expect(saved!.name, 'Laptop Loan');
  });

  testWidgets('DebtFormSheet pre-populates existing debt and blocks reducing amount below totalPaid',
      (WidgetTester tester) async {
    final existing = DebtRecord(
      id: 'd-edit',
      name: 'BPI Card',
      debtType: DebtType.creditCards,
      creditorName: 'BPI',
      originalAmount: 10000,
      currency: AppCurrency.php,
      startDate: DateTime(2026, 10, 1),
      arrangement: PaymentArrangement.flexible,
      payments: [
        DebtPaymentRecord(
          id: 'p1',
          amount: 4000,
          date: DateTime(2026, 11, 1),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: DebtFormSheet(
            existing: existing,
            referenceDate: DateTime(2026, 12, 30),
            onSave: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Debt'), findsOneWidget);
    expect(find.text('BPI Card'), findsOneWidget);
    expect(find.text('Update Debt'), findsOneWidget);

    // Attempting to lower original amount below already paid (4000) is blocked
    await tester.enterText(find.byType(TextFormField).at(0), '3000');
    await tester.tap(find.text('Update Debt'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Cannot be less than already paid'),
      findsOneWidget,
    );
  });

  testWidgets('DebtCard renders custom SVG icon for DebtType',
      (WidgetTester tester) async {
    for (final t in DebtType.values) {
      expect(t.svgAssetPath, startsWith('assets/icons/debt/'));
      expect(t.svgAssetPath, endsWith('.svg'));
      expect(DebtType.svgAssetForLabel(t.label), t.svgAssetPath);
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: DebtCard(
            creditorName: 'BPI Blue Mastercard',
            category: DebtType.creditCards.label,
            originalAmount: 24500,
            paidAmount: 16000,
            currency: AppCurrency.php,
            dueDate: DateTime(2026, 12, 12),
            status: DebtStatus.dueSoon,
            svgAssetPath: DebtType.creditCards.svgAssetPath,
            fallbackIcon: DebtType.creditCards.fallbackIcon,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('UtangScreen filter chips display custom SVG icons and scroll horizontally to Borrowed Money',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const UtangScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('debt_filter_scroll')), findsOneWidget);
    expect(find.byType(Scrollbar), findsNothing);
    expect(find.text('Active'), findsOneWidget);
    expect(find.byType(SvgPicture), findsWidgets);

    final borrowedChip = find.text('Borrowed Money');
    await tester.ensureVisible(borrowedChip);
    await tester.pumpAndSettle();
    await tester.tap(borrowedChip);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
