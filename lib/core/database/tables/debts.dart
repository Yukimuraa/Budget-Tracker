import 'package:drift/drift.dart';

import '../converters/db_converters.dart';
import 'users.dart';

@TableIndex(
  name: 'idx_debts_user_currency_status',
  columns: {#userId, #currency, #status},
)
class Debts extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text().withLength(min: 1, max: 140)();
  TextColumn get debtType => text().map(const DbDebtTypeConverter())();
  TextColumn get currency => text().map(const AppCurrencyConverter())();
  IntColumn get originalAmount => integer()();
  IntColumn get remainingBalance => integer()();
  RealColumn get interestRate => real().nullable()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get paymentArrangement =>
      text().map(const DbPaymentArrangementConverter())();
  TextColumn get notes => text().nullable()();
  TextColumn get status => text()
      .map(const DbDebtStatusConverter())
      .withDefault(const Constant('active'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<Set<Column>> get uniqueKeys => [
        {id, userId},
      ];

  @override
  List<String> get customConstraints => [
        'CHECK (original_amount > 0)',
        'CHECK (remaining_balance >= 0)',
      ];
}
