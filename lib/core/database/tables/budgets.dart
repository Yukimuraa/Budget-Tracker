import 'package:drift/drift.dart';

import '../converters/db_converters.dart';
import 'categories.dart';
import 'users.dart';

@TableIndex(
  name: 'idx_budgets_user_currency_period',
  columns: {#userId, #currency, #year, #month},
)
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.cascade)();
  TextColumn get currency => text().map(const AppCurrencyConverter())();
  IntColumn get allocatedAmount => integer()();
  IntColumn get month => integer()();
  IntColumn get year => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {userId, categoryId, currency, month, year},
      ];

  @override
  List<String> get customConstraints => [
        'CHECK (allocated_amount > 0)',
        'CHECK (month BETWEEN 1 AND 12)',
        'CHECK (year >= 2000)',
        'FOREIGN KEY (category_id, user_id) REFERENCES categories (id, user_id) ON DELETE CASCADE',
      ];
}
