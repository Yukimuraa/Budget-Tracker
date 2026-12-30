import 'package:flutter/material.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/transaction_list_item.dart';

class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.currency,
    required this.type,
    required this.icon,
    this.receiptLabel,
  });

  final String id;
  final String title;
  final String category;
  final DateTime date;
  final double amount;
  final AppCurrency currency;
  final TransactionType type;
  final IconData icon;
  final String? receiptLabel;

  bool get hasReceipt => receiptLabel != null && receiptLabel!.isNotEmpty;

  TransactionRecord copyWith({
    String? id,
    String? title,
    String? category,
    DateTime? date,
    double? amount,
    AppCurrency? currency,
    TransactionType? type,
    IconData? icon,
    String? receiptLabel,
    bool clearReceipt = false,
  }) {
    return TransactionRecord(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      receiptLabel: clearReceipt ? null : (receiptLabel ?? this.receiptLabel),
    );
  }
}

abstract final class TransactionCategories {
  static const Map<String, IconData> expense = {
    'Groceries & Market': Icons.shopping_bag_outlined,
    'Dining & Coffee': Icons.local_cafe_outlined,
    'Shopping': Icons.shopping_cart_outlined,
    'Utilities & Internet': Icons.bolt_outlined,
    'Transport': Icons.directions_bus_outlined,
    'Software & Cloud Tools': Icons.devices_outlined,
    'Health & Wellness': Icons.medical_services_outlined,
    'Housing & Rent': Icons.home_outlined,
    'Personal Care': Icons.spa_outlined,
  };

  static const Map<String, IconData> income = {
    'Salary': Icons.account_balance_wallet_outlined,
    'Bonus': Icons.card_giftcard_outlined,
    'Client Work': Icons.work_outline,
    'Commission': Icons.trending_up_outlined,
    'Business': Icons.storefront_outlined,
    'Side Hustle': Icons.bolt_outlined,
    'Gift': Icons.redeem_outlined,
    'Reimbursement': Icons.replay_outlined,
    'Cashback': Icons.percent_outlined,
    'Interest': Icons.account_balance_outlined,
    'Dividends & Interest': Icons.savings_outlined,
    'Rental': Icons.home_work_outlined,
    'Other Income': Icons.attach_money_outlined,
  };

  /// Session-scoped custom categories kept strictly separate per transaction
  /// type. Persistent storage will connect to the existing Drift `Categories`
  /// table in Phase 3 (no schema migration required).
  static final List<String> _customExpense = [];
  static final List<String> _customIncome = [];

  static List<String> forType(TransactionType type) {
    final defaults = type == TransactionType.income
        ? income.keys.toList()
        : expense.keys.toList();
    final customs =
        type == TransactionType.income ? _customIncome : _customExpense;
    return [...defaults, ...customs];
  }

  /// Adds a trimmed custom category for [type].
  ///
  /// Returns an error message if invalid or duplicate (case-insensitive) within
  /// the same transaction type, or `null` on success.
  static String? addCustom(String rawName, TransactionType type) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return 'Category name is required';
    }
    final existing = forType(type);
    final duplicate = existing.any(
      (c) => c.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      return 'This category already exists';
    }
    if (type == TransactionType.income) {
      _customIncome.add(trimmed);
    } else {
      _customExpense.add(trimmed);
    }
    return null;
  }

  @visibleForTesting
  static void clearCustomForTesting() {
    _customExpense.clear();
    _customIncome.clear();
  }

  /// Exact SVG asset paths for the 13 built-in Income categories.
  ///
  /// Expense category icons remain Material `IconData` in this phase.
  static const Map<String, String> incomeSvgAssets = {
    'Salary': 'assets/icons/income/salary.svg',
    'Bonus': 'assets/icons/income/bonus.svg',
    'Client Work': 'assets/icons/income/client-work.svg',
    'Commission': 'assets/icons/income/commission.svg',
    'Business': 'assets/icons/income/business.svg',
    'Side Hustle': 'assets/icons/income/side-hustle.svg',
    'Gift': 'assets/icons/income/gift.svg',
    'Reimbursement': 'assets/icons/income/reimbursement.svg',
    'Cashback': 'assets/icons/income/cashback.svg',
    'Interest': 'assets/icons/income/interest.svg',
    'Dividends & Interest': 'assets/icons/income/dividends-interest.svg',
    'Rental': 'assets/icons/income/rental.svg',
    'Other Income': 'assets/icons/income/other-income.svg',
  };

  /// Exact SVG asset paths for the 9 built-in Expense categories.
  static const Map<String, String> expenseSvgAssets = {
    'Groceries & Market': 'assets/icons/expense/groceries-market.svg',
    'Dining & Coffee': 'assets/icons/expense/dining-coffee.svg',
    'Shopping': 'assets/icons/expense/shopping.svg',
    'Utilities & Internet': 'assets/icons/expense/utilities-internet.svg',
    'Transport': 'assets/icons/expense/transport.svg',
    'Software & Cloud Tools': 'assets/icons/expense/software-cloud.svg',
    'Health & Wellness': 'assets/icons/expense/health-wellness.svg',
    'Housing & Rent': 'assets/icons/expense/housing-rent.svg',
    'Personal Care': 'assets/icons/expense/personal-care.svg',
  };

  /// Returns the custom SVG asset path for [category] and [type], or `null`
  /// to fall back to Material `IconData` (e.g. custom user-created categories).
  static String? svgAssetFor(String category, TransactionType type) {
    if (type == TransactionType.income) {
      return incomeSvgAssets[category];
    }
    return expenseSvgAssets[category];
  }

  static IconData iconFor(String category, TransactionType type) {
    if (type == TransactionType.income) {
      return income[category] ?? Icons.account_balance_wallet_outlined;
    }
    return expense[category] ?? Icons.receipt_outlined;
  }
}

abstract final class TransactionsMockData {
  static final List<TransactionRecord> initial = [
    TransactionRecord(
      id: 'tx-1',
      title: 'Weekly Groceries — Landers',
      category: 'Groceries & Market',
      date: DateTime(2026, 12, 6),
      amount: 3420.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.shopping_bag_outlined,
      receiptLabel: 'landers_receipt_dec06.jpg',
    ),
    TransactionRecord(
      id: 'tx-2',
      title: 'Morning Pour-Over & Toast',
      category: 'Dining & Coffee',
      date: DateTime(2026, 12, 6),
      amount: 340.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.local_cafe_outlined,
    ),
    TransactionRecord(
      id: 'tx-3',
      title: 'Freelance UI Consultation',
      category: 'Client Work',
      date: DateTime(2026, 12, 5),
      amount: 450.00,
      currency: AppCurrency.usd,
      type: TransactionType.income,
      icon: Icons.work_outline,
    ),
    TransactionRecord(
      id: 'tx-4',
      title: 'Meralco Electric Bill',
      category: 'Utilities & Internet',
      date: DateTime(2026, 12, 4),
      amount: 4280.50,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.bolt_outlined,
      receiptLabel: 'meralco_dec2026.pdf',
    ),
    TransactionRecord(
      id: 'tx-5',
      title: 'Figma Professional Plan',
      category: 'Software & Cloud Tools',
      date: DateTime(2026, 12, 3),
      amount: 15.00,
      currency: AppCurrency.usd,
      type: TransactionType.expense,
      icon: Icons.devices_outlined,
    ),
    TransactionRecord(
      id: 'tx-6',
      title: 'December Salary (1st Half)',
      category: 'Salary',
      date: DateTime(2026, 12, 1),
      amount: 31250.00,
      currency: AppCurrency.php,
      type: TransactionType.income,
      icon: Icons.account_balance_wallet_outlined,
    ),
    TransactionRecord(
      id: 'tx-7',
      title: 'Fiber Internet Subscription',
      category: 'Utilities & Internet',
      date: DateTime(2026, 11, 28),
      amount: 1899.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.bolt_outlined,
    ),
    TransactionRecord(
      id: 'tx-8',
      title: 'Cloud Storage & Backup',
      category: 'Software & Cloud Tools',
      date: DateTime(2026, 11, 24),
      amount: 9.99,
      currency: AppCurrency.usd,
      type: TransactionType.expense,
      icon: Icons.devices_outlined,
    ),
  ];

  static final List<TransactionRecord> longHistory = [
    ...initial,
    TransactionRecord(
      id: 'tx-9',
      title: 'Grab Ride to Ortigas Office',
      category: 'Transport',
      date: DateTime(2026, 11, 21),
      amount: 295.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.directions_bus_outlined,
    ),
    TransactionRecord(
      id: 'tx-10',
      title: 'Pharmacy & Daily Vitamins',
      category: 'Health & Wellness',
      date: DateTime(2026, 11, 18),
      amount: 1340.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.medical_services_outlined,
      receiptLabel: 'pharmacy_nov18.jpg',
    ),
    TransactionRecord(
      id: 'tx-11',
      title: 'Design System Audit Retainer',
      category: 'Client Work',
      date: DateTime(2026, 11, 15),
      amount: 400.00,
      currency: AppCurrency.usd,
      type: TransactionType.income,
      icon: Icons.work_outline,
    ),
    TransactionRecord(
      id: 'tx-12',
      title: 'Apartment Monthly Rent',
      category: 'Housing & Rent',
      date: DateTime(2026, 11, 5),
      amount: 16500.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.home_outlined,
    ),
  ];
}
