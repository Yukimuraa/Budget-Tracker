import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/theme/appearance_settings.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/features/dashboard/presentation/widgets/total_balance_card.dart';
import 'package:budget_tracker/features/settings/presentation/widgets/accent_color_picker_sheet.dart';
import 'package:budget_tracker/features/settings/presentation/widgets/theme_preview_cards.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('All 16 new accent colors plus default Lime are registered', () {
    final hexes = AppColorUtils.presetAccentHexes;
    expect(hexes, contains('#D9F24B')); // Default Lime preserved
    const expectedNew = [
      '#F59E0B', // Amber
      '#F97316', // Orange
      '#F06464', // Coral
      '#E85D8F', // Rose
      '#EC4899', // Pink
      '#9B72CF', // Purple
      '#7657D5', // Violet
      '#3987E8', // Blue
      '#38A9D6', // Sky Blue
      '#16B8B8', // Cyan
      '#159C91', // Teal
      '#299D68', // Green
      '#84B547', // Lime Green
      '#A87958', // Brown
      '#64748B', // Slate
      '#5265C5', // Indigo
    ];
    for (final hex in expectedNew) {
      expect(hexes, contains(hex));
    }
  });

  testWidgets('AccentColorSection renders expanded palette and selects Orange',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    String selectedHex = AppColorUtils.defaultLimeHex;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => AccentColorSection(
                selectedHex: selectedHex,
                onSelected: (hex) => setState(() => selectedHex = hex),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Orange (#F97316)'));
    await tester.pumpAndSettle();
    expect(selectedHex, '#F97316');
    expect(find.text('Orange • #F97316'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ThemePreviewCards scrolls horizontally to reach AMOLED cleanly on 360x780',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    AppThemeMode selected = AppThemeMode.light;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: StatefulBuilder(
              builder: (context, setState) => ThemePreviewCards(
                selected: selected,
                accentColor: const Color(0xFFF97316),
                onChanged: (mode) => setState(() => selected = mode),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final amoledCard = find.byKey(const ValueKey('theme_card_amoled'));
    await tester.ensureVisible(amoledCard);
    await tester.pumpAndSettle();
    await tester.tap(amoledCard);
    await tester.pumpAndSettle();

    expect(selected, AppThemeMode.amoled);
    expect(
      find.byKey(const ValueKey('theme_check_amoled')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test('AccountBalanceCalculator computes Starting + Income - Expenses and keeps currencies separate', () {
    const accounts = [
      AccountBalanceEntry(
        id: 'a1',
        name: 'Cash',
        currency: AppCurrency.php,
        startingBalance: 1000,
        incomeTotal: 5000,
        expenseTotal: 1200,
      ),
      AccountBalanceEntry(
        id: 'a2',
        name: 'GCash',
        currency: AppCurrency.php,
        startingBalance: 500,
        incomeTotal: 2000,
        expenseTotal: 300,
      ),
      AccountBalanceEntry(
        id: 'a3',
        name: 'USD Wallet',
        currency: AppCurrency.usd,
        startingBalance: 100,
        incomeTotal: 250,
        expenseTotal: 50,
      ),
    ];

    // PHP: (1000+5000-1200) + (500+2000-300) = 4800 + 2200 = 7000
    expect(
      AccountBalanceCalculator.totalForCurrency(accounts, AppCurrency.php),
      7000,
    );
    expect(
      AccountBalanceCalculator.incomeForCurrency(accounts, AppCurrency.php),
      7000,
    );
    expect(
      AccountBalanceCalculator.expenseForCurrency(accounts, AppCurrency.php),
      1500,
    );
    // USD: 100 + 250 - 50 = 300 (strictly separate from PHP)
    expect(
      AccountBalanceCalculator.totalForCurrency(accounts, AppCurrency.usd),
      300,
    );
  });

  testWidgets('TotalBalanceCard shows honest empty state and expands account breakdown',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: TotalBalanceCard(
              accounts: [],
              currency: AppCurrency.php,
              hideAmounts: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOTAL BALANCE'), findsOneWidget);
    expect(find.text('Account Breakdown (0)'), findsOneWidget);
    expect(find.text('₱0.00'), findsWidgets);

    await tester.tap(find.text('Account Breakdown (0)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No persisted PHP accounts yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TotalBalanceCard expands populated account rows and respects hideAmounts',
      (WidgetTester tester) async {
    const accounts = [
      AccountBalanceEntry(
        id: 'a1',
        name: 'Primary Cash',
        currency: AppCurrency.php,
        startingBalance: 2000,
        incomeTotal: 1500,
        expenseTotal: 500,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: TotalBalanceCard(
              accounts: accounts,
              currency: AppCurrency.php,
              hideAmounts: true,
              initiallyExpanded: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Primary Cash'), findsOneWidget);
    expect(find.text('₱ ••••••'), findsWidgets);
    expect(find.text('₱3,000.00'), findsNothing);
  });
}
