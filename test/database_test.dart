import 'dart:io';

import 'package:drift/drift.dart' show QueryExecutorUser, Variable, driftRuntimeOptions;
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

  test('Database initializes with schemaVersion 3 and foreign keys enabled',
      () async {
    expect(db.schemaVersion, 3);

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

  test('Cross-user category and debt references are rejected by repository and SQLite FKs',
      () async {
    final userA = await repo.createUser(
      displayName: 'User A',
      email: 'usera@example.com',
    );
    final userB = await repo.createUser(
      displayName: 'User B',
      email: 'userb@example.com',
    );

    final catB = await repo.createCategory(
      userId: userB,
      name: 'B Groceries',
      type: EntryKind.expense,
      currency: AppCurrency.php,
      icon: 'shopping_bag_outlined',
      color: 0xFF718675,
    );
    final debtB = await repo.createDebt(
      userId: userB,
      name: 'B Loan',
      debtType: DbDebtType.loan,
      currency: AppCurrency.php,
      originalAmountMinorUnits: 50000,
      paymentArrangement: DbPaymentArrangement.flexible,
    );

    // Repository-level ownership checks
    await expectLater(
      repo.insertTransaction(
        userId: userA,
        categoryId: catB,
        type: EntryKind.expense,
        amountMinorUnits: 1000,
        currency: AppCurrency.php,
        description: 'Cross-user attempt',
        transactionDate: DateTime(2026, 12, 28),
      ),
      throwsA(isA<OwnershipViolationException>()),
    );
    await expectLater(
      repo.insertBudget(
        userId: userA,
        categoryId: catB,
        currency: AppCurrency.php,
        allocatedAmountMinorUnits: 5000,
        month: 12,
        year: 2026,
      ),
      throwsA(isA<OwnershipViolationException>()),
    );
    await expectLater(
      repo.recordDebtPayment(
        userId: userA,
        debtId: debtB,
        amountMinorUnits: 1000,
        paymentDate: DateTime(2026, 12, 28),
      ),
      throwsA(isA<OwnershipViolationException>()),
    );

    // Raw SQLite composite FK enforcement (bypassing repository)
    await expectLater(
      db.customInsert(
        'INSERT INTO transactions (user_id, category_id, type, amount, currency, description, transaction_date) VALUES (?, ?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(userA),
          Variable.withInt(catB),
          Variable.withString('expense'),
          Variable.withInt(1000),
          Variable.withString('PHP'),
          Variable.withString('Raw SQL cross-user'),
          Variable.withInt(1798416000),
        ],
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customInsert(
        'INSERT INTO budgets (user_id, category_id, currency, allocated_amount, month, year) VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(userA),
          Variable.withInt(catB),
          Variable.withString('PHP'),
          Variable.withInt(10000),
          Variable.withInt(12),
          Variable.withInt(2026),
        ],
      ),
      throwsA(isA<SqliteException>()),
    );
    await expectLater(
      db.customInsert(
        'INSERT INTO debt_payments (user_id, debt_id, amount, payment_date) VALUES (?, ?, ?, ?)',
        variables: [
          Variable.withInt(userA),
          Variable.withInt(debtB),
          Variable.withInt(1000),
          Variable.withInt(1798416000),
        ],
      ),
      throwsA(isA<SqliteException>()),
    );

    // User A sees none of User B's records
    expect(
      await repo.getCategories(userId: userA, currency: AppCurrency.php),
      isEmpty,
    );
    expect(
      await repo.getTransactions(userId: userA, currency: AppCurrency.php),
      isEmpty,
    );
    expect(
      await repo.getBudgets(
        userId: userA,
        currency: AppCurrency.php,
        month: 12,
        year: 2026,
      ),
      isEmpty,
    );
    expect(
      await repo.getDebts(userId: userA, currency: AppCurrency.php),
      isEmpty,
    );
    expect(
      await repo.getDebtPayments(userId: userA, debtId: debtB),
      isEmpty,
    );
  });

  test('Non-destructive v1 to v2 migration preserves existing records and enforces composite FKs',
      () async {
    final tempDir = Directory.systemTemp.createTempSync('budget_v1_mig_');
    addTearDown(() {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    });
    final dbFile = File(p.join(tempDir.path, 'v1.sqlite'));

    // Create a genuine v1 schema with data using raw NativeDatabase
    final v1Executor = NativeDatabase(
      dbFile,
      setup: (raw) {
        raw.execute('PRAGMA user_version = 1;');
        raw.execute('''
      CREATE TABLE users (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        display_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        created_at INTEGER NOT NULL DEFAULT 1700000000,
        updated_at INTEGER NOT NULL DEFAULT 1700000000,
        is_active INTEGER NOT NULL DEFAULT 1
      );
      CREATE TABLE categories (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        currency TEXT NOT NULL,
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL DEFAULT 1700000000,
        updated_at INTEGER NOT NULL DEFAULT 1700000000,
        UNIQUE (user_id, name, type, currency)
      );
      CREATE TABLE transactions (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
        category_id INTEGER NOT NULL REFERENCES categories (id) ON DELETE RESTRICT,
        type TEXT NOT NULL,
        amount INTEGER NOT NULL,
        currency TEXT NOT NULL,
        description TEXT NOT NULL,
        transaction_date INTEGER NOT NULL,
        receipt_path TEXT NULL,
        created_at INTEGER NOT NULL DEFAULT 1700000000,
        updated_at INTEGER NOT NULL DEFAULT 1700000000
      );
      CREATE TABLE budgets (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
        category_id INTEGER NOT NULL REFERENCES categories (id) ON DELETE CASCADE,
        currency TEXT NOT NULL,
        allocated_amount INTEGER NOT NULL,
        month INTEGER NOT NULL,
        year INTEGER NOT NULL,
        created_at INTEGER NOT NULL DEFAULT 1700000000,
        updated_at INTEGER NOT NULL DEFAULT 1700000000,
        UNIQUE (user_id, category_id, currency, month, year)
      );
      CREATE TABLE debts (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        debt_type TEXT NOT NULL,
        currency TEXT NOT NULL,
        original_amount INTEGER NOT NULL,
        remaining_balance INTEGER NOT NULL,
        interest_rate REAL NULL,
        due_date INTEGER NULL,
        payment_arrangement TEXT NOT NULL,
        notes TEXT NULL,
        status TEXT NOT NULL DEFAULT 'active',
        created_at INTEGER NOT NULL DEFAULT 1700000000,
        updated_at INTEGER NOT NULL DEFAULT 1700000000
      );
      CREATE TABLE debt_payments (
        id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users (id) ON DELETE CASCADE,
        debt_id INTEGER NOT NULL REFERENCES debts (id) ON DELETE CASCADE,
        amount INTEGER NOT NULL,
        payment_date INTEGER NOT NULL,
        notes TEXT NULL,
        created_at INTEGER NOT NULL DEFAULT 1700000000
      );
    ''');
        raw.execute(
          "INSERT INTO users (id, display_name, email) VALUES (1, 'Legacy User', 'legacy@example.com');",
        );
        raw.execute(
          "INSERT INTO users (id, display_name, email) VALUES (2, 'Other User', 'other@example.com');",
        );
        raw.execute(
          "INSERT INTO categories (id, user_id, name, type, currency, icon, color) VALUES (1, 1, 'Food', 'expense', 'PHP', 'restaurant', 1);",
        );
        raw.execute(
          "INSERT INTO transactions (id, user_id, category_id, type, amount, currency, description, transaction_date) VALUES (1, 1, 1, 'expense', 25000, 'PHP', 'Legacy lunch', 1700000000);",
        );
        raw.execute(
          "INSERT INTO budgets (id, user_id, category_id, currency, allocated_amount, month, year) VALUES (1, 1, 1, 'PHP', 100000, 12, 2026);",
        );
        raw.execute(
          "INSERT INTO debts (id, user_id, name, debt_type, currency, original_amount, remaining_balance, payment_arrangement) VALUES (1, 1, 'Legacy Loan', 'loan', 'PHP', 50000, 40000, 'flexible');",
        );
        raw.execute(
          "INSERT INTO debt_payments (id, user_id, debt_id, amount, payment_date) VALUES (1, 1, 1, 10000, 1700000000);",
        );
      },
    );
    await v1Executor.ensureOpen(_NoopExecutorUser());
    await v1Executor.close();

    // Open with AppDatabase (v2)
    final migratedDb =
        DatabaseConnection.openWithExecutor(NativeDatabase(dbFile));
    final migratedRepo = BudgetTrackerRepository(migratedDb);

    final legacyUser = await migratedRepo.getUserById(1);
    expect(legacyUser, isNotNull);
    expect(legacyUser!.displayName, 'Legacy User');
    expect(legacyUser.accentColorHex, '#D9F24B');
    expect(legacyUser.safeToSpendColorMode, 'follow_app_color');
    expect(legacyUser.customSafeToSpendColorHex, isNull);

    final txs = await migratedRepo.getTransactions(
      userId: 1,
      currency: AppCurrency.php,
    );
    expect(txs.length, 1);
    expect(txs.single.description, 'Legacy lunch');

    final payments = await migratedRepo.getDebtPayments(userId: 1, debtId: 1);
    expect(payments.length, 1);
    expect(payments.single.amount, 10000);

    // Composite FK rejects User 2 referencing User 1's category after migration
    await expectLater(
      migratedDb.customInsert(
        'INSERT INTO transactions (user_id, category_id, type, amount, currency, description, transaction_date) VALUES (2, 1, \'expense\', 500, \'PHP\', \'Bad\', 1700000000)',
      ),
      throwsA(isA<SqliteException>()),
    );

    await migratedDb.close();
  });
}

class _NoopExecutorUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    dynamic executor,
    dynamic details,
  ) async {}
}
