import 'package:drift/drift.dart';

import '../converters/db_converters.dart';

class Users extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get displayName => text().withLength(min: 1, max: 120)();
  TextColumn get email => text().unique().withLength(min: 3, max: 254)();
  TextColumn get passwordHash =>
      text().withDefault(const Constant(''))();
  BoolColumn get onboardingCompleted =>
      boolean().withDefault(const Constant(false))();
  TextColumn get defaultCurrency => text()
      .map(const AppCurrencyConverter())
      .withDefault(const Constant('PHP'))();
  TextColumn get themeMode =>
      text().withDefault(const Constant('light'))();
  TextColumn get accentColorHex =>
      text().withDefault(const Constant('#D9F24B'))();
  TextColumn get safeToSpendColorMode =>
      text().withDefault(const Constant('follow_app_color'))();
  TextColumn get customSafeToSpendColorHex => text().nullable()();
  BoolColumn get hideAmounts =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
}
