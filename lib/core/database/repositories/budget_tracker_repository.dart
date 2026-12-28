import 'package:drift/drift.dart';

import '../../utils/currency_formatter.dart';
import '../app_database.dart';
import '../converters/db_converters.dart';

class DebtPaymentValidationException implements Exception {
  DebtPaymentValidationException(this.message);
  final String message;

  @override
  String toString() => 'DebtPaymentValidationException: $message';
}

/// User- and currency-scoped repository for Phase 1 local-first persistence.
///
/// Enforces:
/// - Explicit `userId` scoping on every financial record.
/// - Strict PHP/USD separation (queries always filter by [AppCurrency]).
/// - Integer minor units (centavos/cents) for all amounts.
/// - Atomic debt payment insertion + remaining balance update.
class BudgetTrackerRepository {
  BudgetTrackerRepository(this._db);

  final AppDatabase _db;

  Future<int> createUser({
    required String displayName,
    required String email,
    bool isActive = true,
  }) {
    return _db.into(_db.users).insert(
          UsersCompanion.insert(
            displayName: displayName,
            email: email,
            isActive: Value(isActive),
          ),
        );
  }

  Future<User?> getUserById(int userId) {
    return (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
  }

  Future<int> createCategory({
    required int userId,
    required String name,
    required EntryKind type,
    required AppCurrency currency,
    required String icon,
    required int color,
    bool isDefault = false,
  }) {
    return _db.into(_db.categories).insert(
          CategoriesCompanion.insert(
            userId: userId,
            name: name,
            type: type,
            currency: currency,
            icon: icon,
            color: color,
            isDefault: Value(isDefault),
          ),
        );
  }

  Future<List<Category>> getCategories({
    required int userId,
    required AppCurrency currency,
    EntryKind? type,
  }) {
    final query = _db.select(_db.categories)
      ..where((c) => c.userId.equals(userId) & c.currency.equalsValue(currency));
    if (type != null) {
      query.where((c) => c.type.equalsValue(type));
    }
    return query.get();
  }

  Future<int> insertTransaction({
    required int userId,
    required int categoryId,
    required EntryKind type,
    required int amountMinorUnits,
    required AppCurrency currency,
    required String description,
    required DateTime transactionDate,
    String? receiptPath,
  }) {
    return _db.into(_db.transactions).insert(
          TransactionsCompanion.insert(
            userId: userId,
            categoryId: categoryId,
            type: type,
            amount: amountMinorUnits,
            currency: currency,
            description: description,
            transactionDate: transactionDate,
            receiptPath: Value(receiptPath),
          ),
        );
  }

  Future<List<Transaction>> getTransactions({
    required int userId,
    required AppCurrency currency,
    EntryKind? type,
  }) {
    final query = _db.select(_db.transactions)
      ..where(
        (t) => t.userId.equals(userId) & t.currency.equalsValue(currency),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.transactionDate)]);
    if (type != null) {
      query.where((t) => t.type.equalsValue(type));
    }
    return query.get();
  }

  Future<int> sumTransactionsMinorUnits({
    required int userId,
    required AppCurrency currency,
    required EntryKind type,
  }) async {
    final rows = await getTransactions(
      userId: userId,
      currency: currency,
      type: type,
    );
    return rows.fold<int>(0, (sum, row) => sum + row.amount);
  }

  Future<int> insertBudget({
    required int userId,
    required int categoryId,
    required AppCurrency currency,
    required int allocatedAmountMinorUnits,
    required int month,
    required int year,
  }) {
    return _db.into(_db.budgets).insert(
          BudgetsCompanion.insert(
            userId: userId,
            categoryId: categoryId,
            currency: currency,
            allocatedAmount: allocatedAmountMinorUnits,
            month: month,
            year: year,
          ),
        );
  }

  Future<List<Budget>> getBudgets({
    required int userId,
    required AppCurrency currency,
    required int month,
    required int year,
  }) {
    return (_db.select(_db.budgets)
          ..where(
            (b) =>
                b.userId.equals(userId) &
                b.currency.equalsValue(currency) &
                b.month.equals(month) &
                b.year.equals(year),
          ))
        .get();
  }

  Future<int> createDebt({
    required int userId,
    required String name,
    required DbDebtType debtType,
    required AppCurrency currency,
    required int originalAmountMinorUnits,
    required DbPaymentArrangement paymentArrangement,
    double? interestRate,
    DateTime? dueDate,
    String? notes,
  }) {
    return _db.into(_db.debts).insert(
          DebtsCompanion.insert(
            userId: userId,
            name: name,
            debtType: debtType,
            currency: currency,
            originalAmount: originalAmountMinorUnits,
            remainingBalance: originalAmountMinorUnits,
            interestRate: Value(interestRate),
            dueDate: Value(dueDate),
            paymentArrangement: paymentArrangement,
            notes: Value(notes),
          ),
        );
  }

  Future<List<Debt>> getDebts({
    required int userId,
    required AppCurrency currency,
    DbDebtStatus? status,
  }) {
    final query = _db.select(_db.debts)
      ..where(
        (d) => d.userId.equals(userId) & d.currency.equalsValue(currency),
      );
    if (status != null) {
      query.where((d) => d.status.equalsValue(status));
    }
    return query.get();
  }

  /// Atomically inserts a [DebtPayment] and decrements `Debts.remainingBalance`.
  ///
  /// Throws [DebtPaymentValidationException] if the payment exceeds the
  /// remaining balance or is <= 0. Never modifies ordinary `Transactions`.
  Future<int> recordDebtPayment({
    required int userId,
    required int debtId,
    required int amountMinorUnits,
    required DateTime paymentDate,
    String? notes,
  }) {
    if (amountMinorUnits <= 0) {
      throw DebtPaymentValidationException(
        'Payment amount must be greater than zero.',
      );
    }

    return _db.transaction(() async {
      final debt = await (_db.select(_db.debts)
            ..where((d) => d.id.equals(debtId) & d.userId.equals(userId)))
          .getSingleOrNull();

      if (debt == null) {
        throw DebtPaymentValidationException('Debt record not found.');
      }

      if (amountMinorUnits > debt.remainingBalance) {
        throw DebtPaymentValidationException(
          'Payment ($amountMinorUnits) exceeds remaining balance (${debt.remainingBalance}).',
        );
      }

      final paymentId = await _db.into(_db.debtPayments).insert(
            DebtPaymentsCompanion.insert(
              userId: userId,
              debtId: debtId,
              amount: amountMinorUnits,
              paymentDate: paymentDate,
              notes: Value(notes),
            ),
          );

      final updatedBalance = debt.remainingBalance - amountMinorUnits;
      await (_db.update(_db.debts)..where((d) => d.id.equals(debtId))).write(
        DebtsCompanion(
          remainingBalance: Value(updatedBalance),
          updatedAt: Value(DateTime.now()),
        ),
      );

      return paymentId;
    });
  }

  Future<List<DebtPayment>> getDebtPayments({
    required int userId,
    required int debtId,
  }) {
    return (_db.select(_db.debtPayments)
          ..where(
            (p) => p.userId.equals(userId) & p.debtId.equals(debtId),
          )
          ..orderBy([(p) => OrderingTerm.desc(p.paymentDate)]))
        .get();
  }
}
