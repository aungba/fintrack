import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../database/tables/accounts_table.dart';
import '../database/tables/transactions_table.dart' as t;
import '../database/tables/currencies_table.dart';

part 'account_dao.g.dart';

class AccountWithCurrency {
  final Account account;
  final Currency currency;
  final double currentBalance;

  AccountWithCurrency({
    required this.account,
    required this.currency,
    required this.currentBalance,
  });
}

@DriftAccessor(tables: [Accounts, t.Transactions, Currencies])
class AccountDao extends DatabaseAccessor<AppDatabase> with _$AccountDaoMixin {
  AccountDao(super.db);

  Future<List<Account>> getAllAccounts() =>
      (select(accounts)
            ..where((a) => a.isArchived.equals(false))
            ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
          .get();

  Stream<List<Account>> watchAllAccounts() =>
      (select(accounts)
            ..where((a) => a.isArchived.equals(false))
            ..orderBy([(a) => OrderingTerm.asc(a.sortOrder)]))
          .watch();

  Future<Account> getAccountById(int id) =>
      (select(accounts)..where((a) => a.id.equals(id))).getSingle();

  Future<int> insertAccount(AccountsCompanion account) =>
      into(accounts).insert(account);

  Future<bool> updateAccount(Account account) =>
      update(accounts).replace(account);

  Future<void> archiveAccount(int id) =>
      (update(accounts)..where((a) => a.id.equals(id)))
          .write(const AccountsCompanion(isArchived: Value(true)));

  Future<int> deleteAccount(int id) =>
      (delete(accounts)..where((a) => a.id.equals(id))).go();

  Future<double> getAccountBalance(int accountId) async {
    final account = await getAccountById(accountId);
    final txTable = db.transactions;

    // Sum income to this account
    final incomeQuery = selectOnly(txTable)
      ..addColumns([txTable.amount.sum()])
      ..where(txTable.accountId.equals(accountId) &
          txTable.type.equals('income'));
    final incomeResult = await incomeQuery.getSingle();
    final totalIncome = incomeResult.read(txTable.amount.sum()) ?? 0.0;

    // Sum expenses from this account
    final expenseQuery = selectOnly(txTable)
      ..addColumns([txTable.amount.sum()])
      ..where(txTable.accountId.equals(accountId) &
          txTable.type.equals('expense'));
    final expenseResult = await expenseQuery.getSingle();
    final totalExpense = expenseResult.read(txTable.amount.sum()) ?? 0.0;

    // Sum transfers out
    final transferOutQuery = selectOnly(txTable)
      ..addColumns([txTable.amount.sum()])
      ..where(txTable.accountId.equals(accountId) &
          txTable.type.equals('transfer'));
    final transferOutResult = await transferOutQuery.getSingle();
    final totalTransferOut =
        transferOutResult.read(txTable.amount.sum()) ?? 0.0;

    // Sum transfers in
    final transferInQuery = selectOnly(txTable)
      ..addColumns([txTable.amount.sum()])
      ..where(txTable.toAccountId.equals(accountId) &
          txTable.type.equals('transfer'));
    final transferInResult = await transferInQuery.getSingle();
    final totalTransferIn =
        transferInResult.read(txTable.amount.sum()) ?? 0.0;

    return account.initialBalance +
        totalIncome -
        totalExpense -
        totalTransferOut +
        totalTransferIn;
  }

  Stream<List<AccountWithCurrency>> watchAccountsWithCurrency() {
    final query = select(accounts).join([
      innerJoin(currencies, currencies.id.equalsExp(accounts.currencyId)),
    ])
      ..where(accounts.isArchived.equals(false))
      ..orderBy([OrderingTerm.asc(accounts.sortOrder)]);

    return query.watch().asyncMap((rows) async {
      final results = <AccountWithCurrency>[];
      for (final row in rows) {
        final account = row.readTable(accounts);
        final currency = row.readTable(currencies);
        final balance = await getAccountBalance(account.id);
        results.add(AccountWithCurrency(
          account: account,
          currency: currency,
          currentBalance: balance,
        ));
      }
      return results;
    });
  }
}
