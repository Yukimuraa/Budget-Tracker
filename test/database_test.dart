import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:budget_tracker/core/database/app_database.dart';
import 'package:budget_tracker/core/database/converters/db_converters.dart';
import 'package:budget_tracker/core/database/database_connection.dart';
import 'package:budget_tracker/core/database/repositories/budget_tracker_repository.dart';
import 'package:budget_tracker/core/utils/currency_formatter.dart';

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late AppDatabase db;
  late BudgetTrackerRepository repo;

  setUp(() {
    db = DatabaseConnection.openWithExecutor(NativeDatabase.memory());
    repo = BudgetTrackerRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('Database initializes with schemaVersion 1 and foreign keys enabled',
      () async {
    expect(db.schemaVersion, 1);

    final fkRow = await db.customSelect('PRAGMA foreign_keys;').getSingle();
    expect(fkRow.data.values.first, 1);

    // All 6 tables are accessible
    expect(await db.select(db.users).get(), isEmpty);
    expect(await db.select(db.categories).get(), isEmpty);
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await db.select(db.budgets).get(), isEmpty);
    expect(await db.select(db.debts).get(), isEmpty);
    expect(await db.select(db.debtPayments).get(), isEmpty);
  });

  test('MoneyMinorUnits converts major amounts to exact centavos/cents', () {
    expect(MoneyMinorUnits.fromMajor(125.50), 12550);
    expect(MoneyMinorUnits.fromMajor(20.75), 2075);
    expect(MoneyMinorUnits.toMajor(12550), 125.50);
    expect(MoneyMinorUnits.toMajor(2075), 20.75);
  });

  test('User isolation and PHP/USD separation are enforced on transactions',
      () async {
    final user1 = await repo.createUser(
      displayName: 'Alex Rivera',
      email: 'alex@example.com',
    );
    final user2 = await repo.createUser(
      displayName: 'Sam Cruz',
      email: 'sam@example.com',
    );

    final u1PhpCat = await repo.createCategory(
      userId: user1,
      name: 'Groceries',
      type: EntryKind.expense,
      currency: AppCurrency.php,
      icon: 'shopping_bag_outlined',
      color: 0xFF718675,
      isDefault: true,
    );
    final u1UsdCat = await repo.createCategory(
      userId: user1,
      name: 'Software',
      type: EntryKind.expense,
      currency: AppCurrency.usd,
      icon: 'devices_outlined',
      color: 0xFFB98262,
    );
    final u2PhpCat = await repo.createCategory(
      userId: user2,
      name: 'Groceries',
      type: EntryKind.expense,
      currency: AppCurrency.php,
      icon: 'shopping_bag_outlined',
      color: 0xFF718675,
    );

    await repo.insertTransaction(
      userId: user1,
      categoryId: u1PhpCat,
      type: EntryKind.expense,
      amountMinorUnits: MoneyMinorUnits.fromMajor(125.50),
      currency: AppCurrency.php,
      description: 'Market run',
      transactionDate: DateTime(2026, 12, 28),
    );
    await repo.insertTransaction(
      userId: user1,
      categoryId: u1UsdCat,
      type: EntryKind.expense,
      amountMinorUnits: MoneyMinorUnits.fromMajor(20.75),
      currency: AppCurrency.usd,
      description: 'Cloud plan',
      transactionDate: DateTime(2026, 12, 28),
    );
    await repo.insertTransaction(
      userId: user2,
      categoryId: u2PhpCat,
      type: EntryKind.expense,
      amountMinorUnits: MoneyMinorUnits.fromMajor(500.00),
      currency: AppCurrency.php,
      description: 'User 2 groceries',
      transactionDate: DateTime(2026, 12, 28),
    );

    expect(
      await repo.sumTransactionsMinorUnits(
        userId: user1,
        currency: AppCurrency.php,
        type: EntryKind.expense,
      ),
      12550,
    );
    expect(
      await repo.sumTransactionsMinorUnits(
        userId: user1,
        currency: AppCurrency.usd,
        type: EntryKind.expense,
      ),
      2075,
    );
    expect(
      await repo.sumTransactionsMinorUnits(
        userId: user2,
        currency: AppCurrency.php,
        type: EntryKind.expense,
      ),
      50000,
    );
  });

  test('Foreign keys reject orphaned records', () async {
    await expectLater(
      repo.createCategory(
        userId: 9999,
        name: 'Orphan',
        type: EntryKind.expense,
        currency: AppCurrency.php,
        icon: 'receipt_outlined',
        color: 0xFF718675,
      ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('Duplicate budget constraint prevents duplicate (user, category, currency, month, year)',
      () async {
    final userId = await repo.createUser(
      displayName: 'Alex',
      email: 'alex.budget@example.com',
    );
    final catId = await repo.createCategory(
      userId: userId,
      name: 'Dining',
      type: EntryKind.expense,
      currency: AppCurrency.php,
      icon: 'local_cafe_outlined',
      color: 0xFF718675,
    );

    await repo.insertBudget(
      userId: userId,
      categoryId: catId,
      currency: AppCurrency.php,
      allocatedAmountMinorUnits: 500000,
      month: 12,
      year: 2026,
    );

    // Duplicate same user/category/currency/month/year fails
    await expectLater(
      repo.insertBudget(
        userId: userId,
        categoryId: catId,
        currency: AppCurrency.php,
        allocatedAmountMinorUnits: 600000,
        month: 12,
        year: 2026,
      ),
      throwsA(isA<SqliteException>()),
    );

    // Different currency or different month succeeds
    await repo.insertBudget(
      userId: userId,
      categoryId: catId,
      currency: AppCurrency.usd,
      allocatedAmountMinorUnits: 10000,
      month: 12,
      year: 2026,
    );
    final phpBudgets = await repo.getBudgets(
      userId: userId,
      currency: AppCurrency.php,
      month: 12,
      year: 2026,
    );
    expect(phpBudgets.length, 1);
    expect(phpBudgets.first.allocatedAmount, 500000);
  });

  test('Debt payment updates remainingBalance atomically and blocks over-payment',
      () async {
    final userId = await repo.createUser(
      displayName: 'Alex',
      email: 'alex.debt@example.com',
    );
    final debtId = await repo.createDebt(
      userId: userId,
      name: 'BPI Card',
      debtType: DbDebtType.creditCard,
      currency: AppCurrency.php,
      originalAmountMinorUnits: 100000, // PHP 1,000.00
      paymentArrangement: DbPaymentArrangement.flexible,
      notes: 'Monthly statement',
    );

    // Valid partial payment: PHP 400.00
    await repo.recordDebtPayment(
      userId: userId,
      debtId: debtId,
      amountMinorUnits: 40000,
      paymentDate: DateTime(2026, 12, 28),
      notes: 'First payment',
    );

    var debts = await repo.getDebts(
      userId: userId,
      currency: AppCurrency.php,
    );
    expect(debts.single.remainingBalance, 60000);

    // Over-payment: PHP 700.00 > PHP 600.00 remaining
    await expectLater(
      repo.recordDebtPayment(
        userId: userId,
        debtId: debtId,
        amountMinorUnits: 70000,
        paymentDate: DateTime(2026, 12, 28),
      ),
      throwsA(isA<DebtPaymentValidationException>()),
    );

    // Balance and payments remain unchanged after rolled-back failure
    debts = await repo.getDebts(userId: userId, currency: AppCurrency.php);
    expect(debts.single.remainingBalance, 60000);
    final payments = await repo.getDebtPayments(userId: userId, debtId: debtId);
    expect(payments.length, 1);

    // Debt payments remain separate from ordinary transactions
    expect(await db.select(db.transactions).get(), isEmpty);
  });

  test('File-backed database can be closed and reopened preserving records',
      () async {
    final tempDir = Directory.systemTemp.createTempSync('budget_tracker_db_');
    addTearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    final dbFile = File(p.join(tempDir.path, 'test_budget.sqlite'));

    final db1 = DatabaseConnection.openWithExecutor(NativeDatabase(dbFile));
    final repo1 = BudgetTrackerRepository(db1);
    final userId = await repo1.createUser(
      displayName: 'Persistent User',
      email: 'persist@example.com',
    );
    await db1.close();

    final db2 = DatabaseConnection.openWithExecutor(NativeDatabase(dbFile));
    final repo2 = BudgetTrackerRepository(db2);
    final loaded = await repo2.getUserById(userId);
    expect(loaded, isNotNull);
    expect(loaded!.displayName, 'Persistent User');
    expect(loaded.email, 'persist@example.com');
    await db2.close();
  });
}
