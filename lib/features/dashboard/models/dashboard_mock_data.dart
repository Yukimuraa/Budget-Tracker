import 'package:flutter/material.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/debt_card.dart';
import '../../../core/widgets/transaction_list_item.dart';

class MockTransaction {
  const MockTransaction({
    required this.title,
    required this.category,
    required this.date,
    required this.amount,
    required this.currency,
    required this.type,
    required this.icon,
    this.hasReceipt = false,
  });

  final String title;
  final String category;
  final DateTime date;
  final double amount;
  final AppCurrency currency;
  final TransactionType type;
  final IconData icon;
  final bool hasReceipt;
}

class MockBudgetItem {
  const MockBudgetItem({
    required this.categoryName,
    required this.spent,
    required this.limit,
    required this.currency,
  });

  final String categoryName;
  final double spent;
  final double limit;
  final AppCurrency currency;
}

class MockDebtItem {
  const MockDebtItem({
    required this.creditorName,
    required this.category,
    required this.originalAmount,
    required this.paidAmount,
    required this.currency,
    required this.dueDate,
    required this.status,
  });

  final String creditorName;
  final String category;
  final double originalAmount;
  final double paidAmount;
  final AppCurrency currency;
  final DateTime dueDate;
  final DebtStatus status;
}

/// Fictional demonstration data for Phase 0 UI/UX review.
abstract final class DashboardMockData {
  // Safe to Spend preview values (clearly identified as preview/demo data;
  // PHP and USD are always kept strictly separate).
  static const int safeToSpendPhpWhole = 18420;
  static const int safeToSpendPhpCents = 50;
  static const double billsDuePhp = 8500;
  static const double unassignedPhp = 12300;
  static const double setAsidePhp = 15000;

  static const int safeToSpendUsdWhole = 640;
  static const int safeToSpendUsdCents = 25;
  static const double billsDueUsd = 150;
  static const double unassignedUsd = 280;
  static const double setAsideUsd = 350;

  static const double totalBalancePhp = 84620.50;
  static const double totalBalanceUsd = 1420.00;

  static const double monthlyIncomePhp = 62500.00;
  static const double monthlyExpensePhp = 34890.00;

  static const double monthlyIncomeUsd = 850.00;
  static const double monthlyExpenseUsd = 215.50;

  static final List<MockBudgetItem> budgets = [
    const MockBudgetItem(
      categoryName: 'Groceries & Market',
      spent: 9450,
      limit: 12000,
      currency: AppCurrency.php,
    ),
    const MockBudgetItem(
      categoryName: 'Dining & Coffee',
      spent: 4320,
      limit: 5000,
      currency: AppCurrency.php,
    ),
    const MockBudgetItem(
      categoryName: 'Utilities & Internet',
      spent: 6850,
      limit: 6500,
      currency: AppCurrency.php,
    ),
    const MockBudgetItem(
      categoryName: 'Software & Cloud Tools',
      spent: 118,
      limit: 160,
      currency: AppCurrency.usd,
    ),
  ];

  static final List<MockDebtItem> upcomingDebts = [
    MockDebtItem(
      creditorName: 'BPI Blue Mastercard',
      category: 'Credit Cards',
      originalAmount: 24500,
      paidAmount: 16000,
      currency: AppCurrency.php,
      dueDate: DateTime(2026, 12, 12),
      status: DebtStatus.dueSoon,
    ),
    MockDebtItem(
      creditorName: 'Laptop 12-Mo Installment',
      category: 'Installments',
      originalAmount: 48000,
      paidAmount: 32000,
      currency: AppCurrency.php,
      dueDate: DateTime(2026, 12, 20),
      status: DebtStatus.upcoming,
    ),
  ];

  static final List<MockTransaction> recentTransactions = [
    MockTransaction(
      title: 'Weekly Groceries — Landers',
      category: 'Groceries & Market',
      date: DateTime(2026, 12, 6),
      amount: 3420.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.shopping_bag_outlined,
      hasReceipt: true,
    ),
    MockTransaction(
      title: 'Freelance UI Consultation',
      category: 'Client Work',
      date: DateTime(2026, 12, 5),
      amount: 450.00,
      currency: AppCurrency.usd,
      type: TransactionType.income,
      icon: Icons.work_outline,
    ),
    MockTransaction(
      title: 'Meralco Electric Bill',
      category: 'Utilities & Internet',
      date: DateTime(2026, 12, 4),
      amount: 4280.50,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.bolt_outlined,
      hasReceipt: true,
    ),
    MockTransaction(
      title: 'Figma Professional Plan',
      category: 'Software & Cloud Tools',
      date: DateTime(2026, 12, 3),
      amount: 15.00,
      currency: AppCurrency.usd,
      type: TransactionType.expense,
      icon: Icons.devices_outlined,
    ),
    MockTransaction(
      title: 'December Salary (1st Half)',
      category: 'Salary',
      date: DateTime(2026, 12, 1),
      amount: 31250.00,
      currency: AppCurrency.php,
      type: TransactionType.income,
      icon: Icons.account_balance_wallet_outlined,
    ),
  ];

  /// Extended items to verify long-content layout & text truncation.
  static final List<MockTransaction> longContentTransactions = [
    ...recentTransactions,
    MockTransaction(
      title: 'Specialty Coffee & Pastry — Neighborhood Roasters',
      category: 'Dining & Coffee',
      date: DateTime(2026, 11, 29),
      amount: 485.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.local_cafe_outlined,
    ),
    MockTransaction(
      title: 'Cloud Backup & Domain Renewal (Annual)',
      category: 'Software & Cloud Tools',
      date: DateTime(2026, 11, 27),
      amount: 64.00,
      currency: AppCurrency.usd,
      type: TransactionType.expense,
      icon: Icons.cloud_outlined,
      hasReceipt: true,
    ),
    MockTransaction(
      title: 'Neighborhood Pharmacy & Vitamins',
      category: 'Health & Wellness',
      date: DateTime(2026, 11, 25),
      amount: 1340.00,
      currency: AppCurrency.php,
      type: TransactionType.expense,
      icon: Icons.medical_services_outlined,
    ),
  ];
}
