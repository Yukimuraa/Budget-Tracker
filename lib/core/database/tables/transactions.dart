import 'package:drift/drift.dart';

import '../converters/db_converters.dart';
import 'categories.dart';
import 'users.dart';

@TableIndex(
  name: 'idx_transactions_user_currency_date',
  columns: {#userId, #currency, #transactionDate},
)
@TableIndex(
  name: 'idx_transactions_user_category',
  columns: {#userId, #categoryId},
)
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  IntColumn get categoryId =>
      integer().references(Categories, #id, onDelete: KeyAction.restrict)();
  TextColumn get type => text().map(const EntryKindConverter())();
  IntColumn get amount => integer()();
  TextColumn get currency => text().map(const AppCurrencyConverter())();
  TextColumn get description => text().withLength(min: 1, max: 240)();
  DateTimeColumn get transactionDate => dateTime()();
  TextColumn get receiptPath => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
        'CHECK (amount > 0)',
        'FOREIGN KEY (category_id, user_id) REFERENCES categories (id, user_id) ON DELETE RESTRICT',
      ];
}
