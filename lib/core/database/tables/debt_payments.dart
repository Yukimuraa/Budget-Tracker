import 'package:drift/drift.dart';

import 'debts.dart';
import 'users.dart';

@TableIndex(
  name: 'idx_debt_payments_user_debt_date',
  columns: {#userId, #debtId, #paymentDate},
)
class DebtPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get userId =>
      integer().references(Users, #id, onDelete: KeyAction.cascade)();
  IntColumn get debtId =>
      integer().references(Debts, #id, onDelete: KeyAction.cascade)();
  IntColumn get amount => integer()();
  DateTimeColumn get paymentDate => dateTime()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  List<String> get customConstraints => [
        'CHECK (amount > 0)',
        'FOREIGN KEY (debt_id, user_id) REFERENCES debts (id, user_id) ON DELETE CASCADE',
      ];
}
