import 'package:drift/drift.dart';

import '../../theme/appearance_settings.dart';
import '../../utils/currency_formatter.dart';
import '../app_database.dart';
import '../converters/db_converters.dart';

class DebtPaymentValidationException implements Exception {
  DebtPaymentValidationException(this.message);
  final String message;

  @override
  String toString() => 'DebtPaymentValidationException: $message';
}

class OwnershipViolationException implements Exception {
  OwnershipViolationException(this.message);
  final String message;

  @override
  String toString() => 'OwnershipViolationException: $message';
}

/// User- and currency-scoped repository for Phase 1 local-first persistence.
///
/// Enforces:
/// - Explicit `userId` scoping and ownership verification on every operation.
/// - Strict PHP/USD separation (queries always filter by [AppCurrency]).
/// - Integer minor units (centavos/cents) for all amounts.
/// - Atomic debt payment insertion + remaining balance update.
class BudgetTrackerRepository {
  BudgetTrackerRepository(this._db);

  final AppDatabase _db;

  // ---------------------------------------------------------------------------
  // Users & Local Profiles
  // ---------------------------------------------------------------------------

  Future<int> createUser({
    required String displayName,
    required String email,
    String passwordHash = '',
    bool onboardingCompleted = false,
    AppCurrency defaultCurrency = AppCurrency.php,
    String themeMode = 'light',
    String accentColorHex = AppColorUtils.defaultLimeHex,
    String safeToSpendColorMode = 'follow_app_color',
    String? customSafeToSpendColorHex,
    bool hideAmounts = false,
    bool notificationsEnabled = true,
    bool isActive = true,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedAccent = AppColorUtils.normalizeHex(accentColorHex);
    final normalizedCustomCard = customSafeToSpendColorHex != null &&
            AppColorUtils.isValidHex(customSafeToSpendColorHex)
        ? AppColorUtils.normalizeHex(customSafeToSpendColorHex)
        : null;
    return _db.into(_db.users).insert(
          UsersCompanion.insert(
            displayName: displayName.trim(),
            email: normalizedEmail,
            passwordHash: Value(passwordHash),
            onboardingCompleted: Value(onboardingCompleted),
            defaultCurrency: Value(defaultCurrency),
            themeMode: Value(themeMode),
            accentColorHex: Value(normalizedAccent),
            safeToSpendColorMode: Value(safeToSpendColorMode),
            customSafeToSpendColorHex: Value(normalizedCustomCard),
            hideAmounts: Value(hideAmounts),
            notificationsEnabled: Value(notificationsEnabled),
            isActive: Value(isActive),
          ),
        );
  }

  Future<User?> getUserById(int userId) {
    return (_db.select(_db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
  }

  Future<User?> getUserByEmail(String email) {
    final normalized = email.trim().toLowerCase();
    return (_db.select(_db.users)..where((u) => u.email.equals(normalized)))
        .getSingleOrNull();
  }

  Future<List<User>> getActiveUsers() {
    return (_db.select(_db.users)
          ..where((u) => u.isActive.equals(true))
          ..orderBy([(u) => OrderingTerm.asc(u.displayName)]))
        .get();
  }

  Future<void> updateUserProfile({
    required int userId,
    required String displayName,
    required String email,
  }) {
    return (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(
      UsersCompanion(
        displayName: Value(displayName.trim()),
        email: Value(email.trim().toLowerCase()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateUserPreferences({
    required int userId,
    String? displayName,
    AppCurrency? defaultCurrency,
    String? themeMode,
    String? accentColorHex,
    String? safeToSpendColorMode,
    String? customSafeToSpendColorHex,
    bool clearCustomSafeToSpendColor = false,
    bool? hideAmounts,
    bool? notificationsEnabled,
    bool? onboardingCompleted,
  }) {
    final normalizedAccent = accentColorHex != null
        ? AppColorUtils.normalizeHex(accentColorHex)
        : null;
    final Value<String?> customCardValue = clearCustomSafeToSpendColor
        ? const Value(null)
        : (customSafeToSpendColorHex != null &&
                AppColorUtils.isValidHex(customSafeToSpendColorHex)
            ? Value(AppColorUtils.normalizeHex(customSafeToSpendColorHex))
            : const Value.absent());

    return (_db.update(_db.users)..where((u) => u.id.equals(userId))).write(
      UsersCompanion(
        displayName: displayName != null
            ? Value(displayName.trim())
            : const Value.absent(),
        defaultCurrency: defaultCurrency != null
            ? Value(defaultCurrency)
            : const Value.absent(),
        themeMode:
            themeMode != null ? Value(themeMode) : const Value.absent(),
        accentColorHex: normalizedAccent != null
            ? Value(normalizedAccent)
            : const Value.absent(),
        safeToSpendColorMode: safeToSpendColorMode != null
            ? Value(safeToSpendColorMode)
            : const Value.absent(),
        customSafeToSpendColorHex: customCardValue,
        hideAmounts:
            hideAmounts != null ? Value(hideAmounts) : const Value.absent(),
        notificationsEnabled: notificationsEnabled != null
            ? Value(notificationsEnabled)
            : const Value.absent(),
        onboardingCompleted: onboardingCompleted != null
            ? Value(onboardingCompleted)
            : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Categories (user-scoped)
  // ---------------------------------------------------------------------------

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

  Future<void> _assertCategoryOwnedByUser({
    required int userId,
    required int categoryId,
  }) async {
    final cat = await (_db.select(_db.categories)
          ..where((c) => c.id.equals(categoryId) & c.userId.equals(userId)))
        .getSingleOrNull();
    if (cat == null) {
      throw OwnershipViolationException(
        'Category $categoryId does not belong to user $userId.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Transactions (user- & currency-scoped)
  // ---------------------------------------------------------------------------

  Future<int> insertTransaction({
    required int userId,
    required int categoryId,
    required EntryKind type,
    required int amountMinorUnits,
    required AppCurrency currency,
    required String description,
    required DateTime transactionDate,
    String? receiptPath,
  }) async {
    await _assertCategoryOwnedByUser(userId: userId, categoryId: categoryId);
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

  // ---------------------------------------------------------------------------
  // Budgets (user- & currency-scoped)
  // ---------------------------------------------------------------------------

  Future<int> insertBudget({
    required int userId,
    required int categoryId,
    required AppCurrency currency,
    required int allocatedAmountMinorUnits,
    required int month,
    required int year,
  }) async {
    await _assertCategoryOwnedByUser(userId: userId, categoryId: categoryId);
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

  // ---------------------------------------------------------------------------
  // Debts & Debt Payments (user- & currency-scoped, separate from expenses)
  // ---------------------------------------------------------------------------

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
        throw OwnershipViolationException(
          'Debt $debtId does not belong to user $userId.',
        );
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
      await (_db.update(_db.debts)
            ..where((d) => d.id.equals(debtId) & d.userId.equals(userId)))
          .write(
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
