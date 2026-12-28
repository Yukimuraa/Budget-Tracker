import 'package:drift/drift.dart';

import '../utils/currency_formatter.dart';
import 'converters/db_converters.dart';
import 'migrations/schema_migrations.dart';
import 'tables/budgets.dart';
import 'tables/categories.dart';
import 'tables/debt_payments.dart';
import 'tables/debts.dart';
import 'tables/transactions.dart';
import 'tables/users.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Users,
    Categories,
    Transactions,
    Budgets,
    Debts,
    DebtPayments,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => SchemaMigrations.currentVersion;

  @override
  MigrationStrategy get migration => SchemaMigrations.buildStrategy(this);
}
