import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:budget_tracker/core/theme/app_theme.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';
import 'package:budget_tracker/core/widgets/budget_progress_bar.dart';
import 'package:budget_tracker/core/widgets/category_icon.dart';
import 'package:budget_tracker/core/widgets/transaction_list_item.dart';
import 'package:budget_tracker/features/transactions/models/transaction_models.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('BudgetProgressBar hides bar graph when showProgressBar is false and shows custom SVG icon',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: BudgetProgressBar(
              categoryName: 'Groceries & Market',
              spent: 9450,
              limit: 12000,
              currency: AppCurrency.php,
              svgAssetPath: TransactionCategories.svgAssetFor(
                'Groceries & Market',
                TransactionType.expense,
              ),
              fallbackIcon: TransactionCategories.iconFor(
                'Groceries & Market',
                TransactionType.expense,
              ),
              showProgressBar: false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('Groceries & Market'), findsOneWidget);
    expect(find.text('On track'), findsOneWidget);
    expect(find.text('₱9,450 of ₱12,000'), findsOneWidget);
    expect(find.text('₱2,550 left'), findsOneWidget);
  });

  testWidgets('Income and Expense TransactionListItems render custom SVG icons via CategorySvgIcon',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Column(
            children: [
              TransactionListItem(
                title: 'December Salary',
                category: 'Salary',
                date: DateTime(2026, 12, 1),
                amount: 31250,
                currency: AppCurrency.php,
                type: TransactionType.income,
                icon: TransactionCategories.iconFor(
                  'Salary',
                  TransactionType.income,
                ),
                svgAssetPath: TransactionCategories.svgAssetFor(
                  'Salary',
                  TransactionType.income,
                ),
              ),
              TransactionListItem(
                title: 'Online Order',
                category: 'Shopping',
                date: DateTime(2026, 12, 2),
                amount: 1200,
                currency: AppCurrency.php,
                type: TransactionType.expense,
                icon: TransactionCategories.iconFor(
                  'Shopping',
                  TransactionType.expense,
                ),
                svgAssetPath: TransactionCategories.svgAssetFor(
                  'Shopping',
                  TransactionType.expense,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsNWidgets(2));
  });

  testWidgets('CategorySvgIcon falls back cleanly to Material Icon when svgAssetPath is null',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: CategoryIconBadge(
            icon: Icons.receipt_outlined,
            svgAssetPath: null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SvgPicture), findsNothing);
    expect(find.byIcon(Icons.receipt_outlined), findsOneWidget);
  });
}
