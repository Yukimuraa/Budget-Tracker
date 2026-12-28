import 'package:drift/drift.dart';

import '../converters/db_converters.dart';
import 'users.dart';

@TableIndex(name: 'idx_categories_user_currency_type', columns: {#userId, #currency, #type})
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get type => text().map(const EntryKindConverter())();
  TextColumn get currency => text().map(const AppCurrencyConverter())();
  TextColumn get icon => text().withLength(min: 1, max: 64)();
  IntColumn get color => integer()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {userId, name, type, currency},
        {id, userId},
      ];
}
