import 'package:flutter/material.dart';

import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/debt_card.dart';

enum DebtType {
  creditCards(
    'Credit Cards',
    'assets/icons/debt/credit-cards.svg',
    Icons.credit_card_outlined,
  ),
  loans(
    'Loans',
    'assets/icons/debt/loans.svg',
    Icons.account_balance_outlined,
  ),
  installments(
    'Installments',
    'assets/icons/debt/installments.svg',
    Icons.calendar_month_outlined,
  ),
  borrowedMoney(
    'Borrowed Money',
    'assets/icons/debt/borrowed-money.svg',
    Icons.handshake_outlined,
  );

  const DebtType(this.label, this.svgAssetPath, this.fallbackIcon);
  final String label;
  final String svgAssetPath;
  final IconData fallbackIcon;

  /// Resolves the custom SVG asset path from a display label (used by Home
  /// summary cards that store category labels), or `null` when unmatched.
  static String? svgAssetForLabel(String label) {
    for (final type in DebtType.values) {
      if (type.label == label) return type.svgAssetPath;
    }
    return null;
  }

  /// Resolves the fallback Material icon from a display label.
  static IconData fallbackIconForLabel(String label) {
    for (final type in DebtType.values) {
      if (type.label == label) return type.fallbackIcon;
    }
    return Icons.receipt_outlined;
  }
}

enum PaymentArrangement {
  fixedMonthly('Fixed Monthly'),
  flexible('Flexible');

  const PaymentArrangement(this.label);
  final String label;
}

class DebtPaymentRecord {
  const DebtPaymentRecord({
    required this.id,
    required this.amount,
    required this.date,
    this.notes,
    this.receiptLabel,
  });

  final String id;
  final double amount;
  final DateTime date;
  final String? notes;
  final String? receiptLabel;
}

class DebtRecord {
  const DebtRecord({
    required this.id,
    required this.name,
    required this.debtType,
    this.creditorName,
    required this.originalAmount,
    required this.currency,
    required this.startDate,
    this.dueDate,
    required this.arrangement,
    this.expectedMonthlyPayment,
    this.notes,
    this.statementLabel,
    this.payments = const [],
    this.isArchived = false,
  });

  final String id;
  final String name;
  final DebtType debtType;
  final String? creditorName;
  final double originalAmount;
  final AppCurrency currency;
  final DateTime startDate;
  final DateTime? dueDate;
  final PaymentArrangement arrangement;
  final double? expectedMonthlyPayment;
  final String? notes;
  final String? statementLabel;
  final List<DebtPaymentRecord> payments;
  final bool isArchived;

  double get totalPaid =>
      payments.fold(0.0, (sum, payment) => sum + payment.amount);

  double get remainingBalance =>
      (originalAmount - totalPaid).clamp(0.0, originalAmount);

  String get displayTitle =>
      (creditorName != null && creditorName!.trim().isNotEmpty)
          ? '$name (${creditorName!.trim()})'
          : name;

  DebtStatus statusOn(DateTime referenceDate) {
    if (remainingBalance <= 0.009) return DebtStatus.paid;
    if (dueDate == null) return DebtStatus.upcoming;
    final daysUntilDue = dueDate!.difference(referenceDate).inDays;
    if (daysUntilDue < 0) return DebtStatus.overdue;
    if (daysUntilDue <= 7) return DebtStatus.dueSoon;
    return DebtStatus.upcoming;
  }

  DebtRecord copyWith({
    String? id,
    String? name,
    DebtType? debtType,
    String? creditorName,
    double? originalAmount,
    AppCurrency? currency,
    DateTime? startDate,
    DateTime? dueDate,
    bool clearDueDate = false,
    PaymentArrangement? arrangement,
    double? expectedMonthlyPayment,
    bool clearExpectedMonthly = false,
    String? notes,
    String? statementLabel,
    bool clearStatement = false,
    List<DebtPaymentRecord>? payments,
    bool? isArchived,
  }) {
    return DebtRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      debtType: debtType ?? this.debtType,
      creditorName: creditorName ?? this.creditorName,
      originalAmount: originalAmount ?? this.originalAmount,
      currency: currency ?? this.currency,
      startDate: startDate ?? this.startDate,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      arrangement: arrangement ?? this.arrangement,
      expectedMonthlyPayment: clearExpectedMonthly
          ? null
          : (expectedMonthlyPayment ?? this.expectedMonthlyPayment),
      notes: notes ?? this.notes,
      statementLabel:
          clearStatement ? null : (statementLabel ?? this.statementLabel),
      payments: payments ?? this.payments,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}

abstract final class UtangMockData {
  static final List<DebtRecord> initial = [
    DebtRecord(
      id: 'd-1',
      name: 'BPI Blue Mastercard',
      debtType: DebtType.creditCards,
      creditorName: 'BPI',
      originalAmount: 24500,
      currency: AppCurrency.php,
      startDate: DateTime(2026, 9, 12),
      dueDate: DateTime(2026, 12, 12),
      arrangement: PaymentArrangement.flexible,
      notes: 'Statement balance from Q3 travel & groceries.',
      statementLabel: 'bpi_statement_nov2026.pdf',
      payments: [
        DebtPaymentRecord(
          id: 'p-1',
          amount: 10000,
          date: DateTime(2026, 10, 10),
          notes: 'October partial payment',
        ),
        DebtPaymentRecord(
          id: 'p-2',
          amount: 6000,
          date: DateTime(2026, 11, 11),
          notes: 'November payment',
          receiptLabel: 'bpi_nov_receipt.jpg',
        ),
      ],
    ),
    DebtRecord(
      id: 'd-2',
      name: 'Laptop 12-Mo Installment',
      debtType: DebtType.installments,
      creditorName: 'Power Mac Center',
      originalAmount: 48000,
      currency: AppCurrency.php,
      startDate: DateTime(2026, 4, 20),
      dueDate: DateTime(2026, 12, 20),
      arrangement: PaymentArrangement.fixedMonthly,
      expectedMonthlyPayment: 4000,
      notes: '0% installment, 8 of 12 months paid.',
      payments: [
        DebtPaymentRecord(
          id: 'p-3',
          amount: 28000,
          date: DateTime(2026, 10, 20),
          notes: 'Months 1–7',
        ),
        DebtPaymentRecord(
          id: 'p-4',
          amount: 4000,
          date: DateTime(2026, 11, 20),
          notes: 'Month 8 installment',
        ),
      ],
    ),
    DebtRecord(
      id: 'd-3',
      name: 'Personal Emergency Loan',
      debtType: DebtType.loans,
      creditorName: 'UnionBank',
      originalAmount: 600,
      currency: AppCurrency.usd,
      startDate: DateTime(2026, 8, 1),
      dueDate: DateTime(2026, 12, 28),
      arrangement: PaymentArrangement.fixedMonthly,
      expectedMonthlyPayment: 150,
      payments: [
        DebtPaymentRecord(
          id: 'p-5',
          amount: 300,
          date: DateTime(2026, 11, 1),
          notes: '2 monthly installments',
        ),
      ],
    ),
    DebtRecord(
      id: 'd-4',
      name: 'Borrowed Cash — Marco',
      debtType: DebtType.borrowedMoney,
      creditorName: 'Marco Santos',
      originalAmount: 5000,
      currency: AppCurrency.php,
      startDate: DateTime(2026, 11, 1),
      dueDate: null,
      arrangement: PaymentArrangement.flexible,
      notes: 'Shared dinner & concert tickets.',
      payments: [
        DebtPaymentRecord(
          id: 'p-6',
          amount: 2000,
          date: DateTime(2026, 11, 18),
          notes: 'GCash transfer',
        ),
      ],
    ),
  ];
}
