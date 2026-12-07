import '../../../core/utils/currency_formatter.dart';

class BudgetRecord {
  const BudgetRecord({
    required this.id,
    required this.name,
    required this.category,
    required this.currency,
    required this.monthlyLimit,
    required this.spent,
    required this.month,
    required this.year,
  });

  final String id;
  final String name;
  final String category;
  final AppCurrency currency;
  final double monthlyLimit;
  final double spent;
  final int month;
  final int year;

  double get remaining => monthlyLimit - spent;
  bool get isExceeded => spent > monthlyLimit;

  BudgetRecord copyWith({
    String? id,
    String? name,
    String? category,
    AppCurrency? currency,
    double? monthlyLimit,
    double? spent,
    int? month,
    int? year,
  }) {
    return BudgetRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      currency: currency ?? this.currency,
      monthlyLimit: monthlyLimit ?? this.monthlyLimit,
      spent: spent ?? this.spent,
      month: month ?? this.month,
      year: year ?? this.year,
    );
  }
}

abstract final class BudgetMockData {
  static const List<String> categories = [
    'Groceries & Market',
    'Dining & Coffee',
    'Utilities & Internet',
    'Transport',
    'Software & Cloud Tools',
    'Health & Wellness',
    'Housing & Rent',
    'Personal Care',
  ];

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

  static final List<BudgetRecord> initial = [
    const BudgetRecord(
      id: 'b-1',
      name: 'Home Groceries',
      category: 'Groceries & Market',
      currency: AppCurrency.php,
      monthlyLimit: 12000,
      spent: 9450,
      month: 12,
      year: 2026,
    ),
    const BudgetRecord(
      id: 'b-2',
      name: 'Coffee & Eating Out',
      category: 'Dining & Coffee',
      currency: AppCurrency.php,
      monthlyLimit: 5000,
      spent: 4320,
      month: 12,
      year: 2026,
    ),
    const BudgetRecord(
      id: 'b-3',
      name: 'Power, Water & Fiber',
      category: 'Utilities & Internet',
      currency: AppCurrency.php,
      monthlyLimit: 6500,
      spent: 6850,
      month: 12,
      year: 2026,
    ),
    const BudgetRecord(
      id: 'b-4',
      name: 'Work Subscriptions',
      category: 'Software & Cloud Tools',
      currency: AppCurrency.usd,
      monthlyLimit: 160,
      spent: 118,
      month: 12,
      year: 2026,
    ),
    const BudgetRecord(
      id: 'b-5',
      name: 'November Groceries',
      category: 'Groceries & Market',
      currency: AppCurrency.php,
      monthlyLimit: 11500,
      spent: 10900,
      month: 11,
      year: 2026,
    ),
  ];
}
