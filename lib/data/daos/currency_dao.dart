import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../database/tables/currencies_table.dart';

part 'currency_dao.g.dart';

@DriftAccessor(tables: [Currencies])
class CurrencyDao extends DatabaseAccessor<AppDatabase> with _$CurrencyDaoMixin {
  CurrencyDao(super.db);

  Future<List<Currency>> getAllCurrencies() => select(currencies).get();

  Stream<List<Currency>> watchAllCurrencies() => select(currencies).watch();

  Future<Currency> getCurrencyById(int id) =>
      (select(currencies)..where((c) => c.id.equals(id))).getSingle();

  Future<Currency> getBaseCurrency() =>
      (select(currencies)..where((c) => c.isBase.equals(true))).getSingle();

  Stream<Currency> watchBaseCurrency() =>
      (select(currencies)..where((c) => c.isBase.equals(true))).watchSingle();

  Future<int> insertCurrency(CurrenciesCompanion currency) =>
      into(currencies).insert(currency);

  Future<bool> updateCurrency(Currency currency) =>
      update(currencies).replace(currency);

  Future<int> deleteCurrency(int id) =>
      (delete(currencies)..where((c) => c.id.equals(id))).go();

  Future<void> setBaseCurrency(int currencyId) async {
    await transaction(() async {
      // Unset all base currencies
      await (update(currencies)
            ..where((c) => c.isBase.equals(true)))
          .write(const CurrenciesCompanion(isBase: Value(false)));
      // Set the new base
      await (update(currencies)
            ..where((c) => c.id.equals(currencyId)))
          .write(const CurrenciesCompanion(isBase: Value(true)));
    });
  }
}
