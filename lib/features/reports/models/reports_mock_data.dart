import '../../../core/utils/currency_formatter.dart';

enum ReportDateRange {
  fullMonth('Full Month'),
  firstHalf('Days 1–15'),
  secondHalf('Days 16–End');

  const ReportDateRange(this.label);
  final String label;
}

class CategorySpend {
  const CategorySpend({
    required this.category,
    required this.amount,
  });

  final String category;
  final double amount;
}

class MonthlyTrendPoint {
  const MonthlyTrendPoint({
    required this.monthLabel,
    required this.income,
    required this.expense,
  });

  final String monthLabel;
  final double income;
  final double expense;
}

class CurrencyReportSnapshot {
  const CurrencyReportSnapshot({
    required this.currency,
    required this.incomeTotal,
    required this.expenseTotal,
    required this.previousIncomeTotal,
    required this.previousExpenseTotal,
    required this.transactionCount,
    required this.categoryBreakdown,
    required this.monthlyTrends,
    required this.summaryNote,
  });

  final AppCurrency currency;
  final double incomeTotal;
  final double expenseTotal;
  final double previousIncomeTotal;
  final double previousExpenseTotal;
  final int transactionCount;
  final List<CategorySpend> categoryBreakdown;
  final List<MonthlyTrendPoint> monthlyTrends;
  final String summaryNote;

  double get netDifference => incomeTotal - expenseTotal;
  double get previousNet => previousIncomeTotal - previousExpenseTotal;

  CategorySpend? get highestCategory =>
      categoryBreakdown.isEmpty ? null : categoryBreakdown.first;
}

/// Realistic fictional demonstration data for Reports.
/// PHP and USD reports are strictly separate — no currency conversion is performed.
abstract final class ReportsMockData {
  static const List<String> monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static CurrencyReportSnapshot? getReport({
    required AppCurrency currency,
    required int month,
    required int year,
    required ReportDateRange range,
  }) {
    // Only Dec 2026 & Nov 2026 have populated demo data; other months show empty state.
    if (year != 2026 || (month != 12 && month != 11)) {
      return null;
    }

    final factor = switch (range) {
      ReportDateRange.fullMonth => 1.0,
      ReportDateRange.firstHalf => 0.52,
      ReportDateRange.secondHalf => 0.48,
    };

    if (currency == AppCurrency.php) {
      final isDec = month == 12;
      final income = (isDec ? 62500.0 : 59000.0) * factor;
      final expense = (isDec ? 34890.0 : 38240.0) * factor;
      final categories = isDec
          ? [
              CategorySpend(category: 'Housing & Rent', amount: 16500 * factor),
              CategorySpend(
                category: 'Groceries & Market',
                amount: 9450 * factor,
              ),
              CategorySpend(
                category: 'Utilities & Internet',
                amount: 4280 * factor,
              ),
              CategorySpend(category: 'Dining & Coffee', amount: 2820 * factor),
              CategorySpend(category: 'Transport', amount: 1840 * factor),
            ]
          : [
              CategorySpend(category: 'Housing & Rent', amount: 16500 * factor),
              CategorySpend(
                category: 'Groceries & Market',
                amount: 10900 * factor,
              ),
              CategorySpend(
                category: 'Utilities & Internet',
                amount: 5100 * factor,
              ),
              CategorySpend(category: 'Dining & Coffee', amount: 3640 * factor),
              CategorySpend(
                category: 'Health & Wellness',
                amount: 2100 * factor,
              ),
            ];

      return CurrencyReportSnapshot(
        currency: AppCurrency.php,
        incomeTotal: income,
        expenseTotal: expense,
        previousIncomeTotal: (isDec ? 59000.0 : 58000.0) * factor,
        previousExpenseTotal: (isDec ? 38240.0 : 36100.0) * factor,
        transactionCount: range == ReportDateRange.fullMonth ? 18 : 9,
        categoryBreakdown: categories,
        monthlyTrends: const [
          MonthlyTrendPoint(monthLabel: 'Jul', income: 56000, expense: 34200),
          MonthlyTrendPoint(monthLabel: 'Aug', income: 58000, expense: 37500),
          MonthlyTrendPoint(monthLabel: 'Sep', income: 57500, expense: 33900),
          MonthlyTrendPoint(monthLabel: 'Oct', income: 58000, expense: 36100),
          MonthlyTrendPoint(monthLabel: 'Nov', income: 59000, expense: 38240),
          MonthlyTrendPoint(monthLabel: 'Dec', income: 62500, expense: 34890),
        ],
        summaryNote: isDec
            ? 'PHP spending decreased compared to November while income rose slightly.'
            : 'November PHP expenses were higher due to utilities and groceries.',
      );
    }

    // USD Report
    final isDec = month == 12;
    final income = (isDec ? 850.0 : 800.0) * factor;
    final expense = (isDec ? 215.5 : 264.0) * factor;
    final categories = isDec
        ? [
            CategorySpend(
              category: 'Software & Cloud Tools',
              amount: 118.0 * factor,
            ),
            CategorySpend(category: 'Online Learning', amount: 58.0 * factor),
            CategorySpend(category: 'Digital Services', amount: 39.5 * factor),
          ]
        : [
            CategorySpend(
              category: 'Software & Cloud Tools',
              amount: 142.0 * factor,
            ),
            CategorySpend(category: 'Hardware & Gear', amount: 82.0 * factor),
            CategorySpend(category: 'Digital Services', amount: 40.0 * factor),
          ];

    return CurrencyReportSnapshot(
      currency: AppCurrency.usd,
      incomeTotal: income,
      expenseTotal: expense,
      previousIncomeTotal: (isDec ? 800.0 : 750.0) * factor,
      previousExpenseTotal: (isDec ? 264.0 : 230.0) * factor,
      transactionCount: range == ReportDateRange.fullMonth ? 6 : 3,
      categoryBreakdown: categories,
      monthlyTrends: const [
        MonthlyTrendPoint(monthLabel: 'Jul', income: 650, expense: 190),
        MonthlyTrendPoint(monthLabel: 'Aug', income: 700, expense: 210),
        MonthlyTrendPoint(monthLabel: 'Sep', income: 720, expense: 195),
        MonthlyTrendPoint(monthLabel: 'Oct', income: 750, expense: 230),
        MonthlyTrendPoint(monthLabel: 'Nov', income: 800, expense: 264),
        MonthlyTrendPoint(monthLabel: 'Dec', income: 850, expense: 215.5),
      ],
      summaryNote: isDec
          ? 'USD freelance income exceeded software and cloud expenses.'
          : 'USD expenses included a one-time hardware accessory purchase.',
    );
  }
}
