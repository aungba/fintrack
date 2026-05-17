import 'package:drift/drift.dart';
import 'currencies_table.dart';

class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get type => text()(); // cash, bank, savings, credit_card, e_wallet
  IntColumn get currencyId => integer().references(Currencies, #id)();
  RealColumn get initialBalance => real().withDefault(const Constant(0.0))();
  IntColumn get color => integer().withDefault(const Constant(0xFF4CAF50))();
  TextColumn get icon => text().withDefault(const Constant('wallet'))();
  TextColumn get notes => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}
