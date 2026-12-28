import 'package:drift/drift.dart';

import '../../utils/currency_formatter.dart';

enum EntryKind {
  income('income'),
  expense('expense');

  const EntryKind(this.dbValue);
  final String dbValue;
}

enum DbDebtType {
  creditCard('credit_card'),
  loan('loan'),
  installment('installment'),
  borrowedMoney('borrowed_money');

  const DbDebtType(this.dbValue);
  final String dbValue;
}

enum DbPaymentArrangement {
  fixedMonthly('fixed_monthly'),
  flexible('flexible');

  const DbPaymentArrangement(this.dbValue);
  final String dbValue;
}

enum DbDebtStatus {
  active('active'),
  archived('archived');

  const DbDebtStatus(this.dbValue);
  final String dbValue;
}

/// Converts between [AppCurrency] and SQLite text (`PHP` / `USD`).
class AppCurrencyConverter extends TypeConverter<AppCurrency, String> {
  const AppCurrencyConverter();

  @override
  AppCurrency fromSql(String fromDb) {
    return AppCurrency.values.firstWhere(
      (c) => c.code == fromDb,
      orElse: () => throw ArgumentError('Unsupported currency in DB: $fromDb'),
    );
  }

  @override
  String toSql(AppCurrency value) => value.code;
}

class EntryKindConverter extends TypeConverter<EntryKind, String> {
  const EntryKindConverter();

  @override
  EntryKind fromSql(String fromDb) {
    return EntryKind.values.firstWhere(
      (e) => e.dbValue == fromDb,
      orElse: () => throw ArgumentError('Unsupported entry kind in DB: $fromDb'),
    );
  }

  @override
  String toSql(EntryKind value) => value.dbValue;
}

class DbDebtTypeConverter extends TypeConverter<DbDebtType, String> {
  const DbDebtTypeConverter();

  @override
  DbDebtType fromSql(String fromDb) {
    return DbDebtType.values.firstWhere(
      (e) => e.dbValue == fromDb,
      orElse: () => throw ArgumentError('Unsupported debt type in DB: $fromDb'),
    );
  }

  @override
  String toSql(DbDebtType value) => value.dbValue;
}

class DbPaymentArrangementConverter
    extends TypeConverter<DbPaymentArrangement, String> {
  const DbPaymentArrangementConverter();

  @override
  DbPaymentArrangement fromSql(String fromDb) {
    return DbPaymentArrangement.values.firstWhere(
      (e) => e.dbValue == fromDb,
      orElse: () =>
          throw ArgumentError('Unsupported payment arrangement in DB: $fromDb'),
    );
  }

  @override
  String toSql(DbPaymentArrangement value) => value.dbValue;
}

class DbDebtStatusConverter extends TypeConverter<DbDebtStatus, String> {
  const DbDebtStatusConverter();

  @override
  DbDebtStatus fromSql(String fromDb) {
    return DbDebtStatus.values.firstWhere(
      (e) => e.dbValue == fromDb,
      orElse: () =>
          throw ArgumentError('Unsupported debt status in DB: $fromDb'),
    );
  }

  @override
  String toSql(DbDebtStatus value) => value.dbValue;
}

/// Exact integer minor-unit conversion helpers (PHP centavos / USD cents).
abstract final class MoneyMinorUnits {
  static int fromMajor(double majorAmount) => (majorAmount * 100).round();

  static double toMajor(int minorUnits) => minorUnits / 100.0;
}
