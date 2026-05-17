import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../database/tables/transactions_table.dart';
import '../database/tables/accounts_table.dart';
import '../database/tables/categories_table.dart';
import '../database/tables/currencies_table.dart';

part 'transaction_dao.g.dart';

class TransactionWithDetails {
  final Transaction transaction;
  final Account account;
  final Account? toAccount;
  final Category category;
  final Currency currency;

  TransactionWithDetails({
    required this.transaction,
    required this.account,
    this.toAccount,
    required this.category,
    required this.currency,
  });
}

class CategorySpending {
  final Category category;
  final double totalAmount;

  CategorySpending({required this.category, required this.totalAmount});
}

@DriftAccessor(tables: [Transactions, Accounts, Categories, Currencies])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  Future<int> insertTransaction(TransactionsCompanion transaction) =>
      into(transactions).insert(transaction);

  Future<bool> updateTransaction(Transaction transaction) =>
      update(transactions).replace(transaction);

  Future<int> deleteTransaction(int id) =>
      (delete(transactions)..where((t) => t.id.equals(id))).go();

  Future<Transaction> getTransactionById(int id) =>
      (select(transactions)..where((t) => t.id.equals(id))).getSingle();

  Stream<List<TransactionWithDetails>> watchAllTransactions({
    String? type,
    int? accountId,
    int? categoryId,
    DateTime? startDate,
    DateTime? endDate,
    String? search,
    int? limit,
  }) {
    final accountsAlias = alias(accounts, 'a');
    final toAccountsAlias = alias(accounts, 'ta');

    final query = select(transactions).join([
      innerJoin(accountsAlias,
          accountsAlias.id.equalsExp(transactions.accountId)),
      leftOuterJoin(toAccountsAlias,
          toAccountsAlias.id.equalsExp(transactions.toAccountId)),
      innerJoin(
          categories, categories.id.equalsExp(transactions.categoryId)),
      innerJoin(
          currencies, currencies.id.equalsExp(transactions.currencyId)),
    ]);

    if (type != null) {
      query.where(transactions.type.equals(type));
    }
    if (accountId != null) {
      query.where(transactions.accountId.equals(accountId) |
          transactions.toAccountId.equals(accountId));
    }
    if (categoryId != null) {
      query.where(transactions.categoryId.equals(categoryId));
    }
    if (startDate != null) {
      query.where(transactions.date
          .isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query.where(transactions.date
          .isSmallerOrEqualValue(endDate));
    }
    if (search != null && search.isNotEmpty) {
      query.where(transactions.description.like('%$search%'));
    }

    query.orderBy([OrderingTerm.desc(transactions.date)]);

    if (limit != null) {
      query.limit(limit);
    }

    return query.watch().map((rows) {
      return rows.map((row) {
        return TransactionWithDetails(
          transaction: row.readTable(transactions),
          account: row.readTable(accountsAlias),
          toAccount: row.readTableOrNull(toAccountsAlias),
          category: row.readTable(categories),
          currency: row.readTable(currencies),
        );
      }).toList();
    });
  }

  Future<double> getTotalByType(String type, {
    DateTime? startDate,
    DateTime? endDate,
    List<int>? categoryIds,
  }) async {
    final query = selectOnly(transactions)
      ..addColumns([transactions.amount.sum()])
      ..where(transactions.type.equals(type));

    if (startDate != null) {
      query.where(transactions.date.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query.where(transactions.date.isSmallerOrEqualValue(endDate));
    }
    if (categoryIds != null && categoryIds.isNotEmpty) {
      query.where(transactions.categoryId.isIn(categoryIds));
    }

    final result = await query.getSingle();
    return result.read(transactions.amount.sum()) ?? 0.0;
  }

  Future<List<CategorySpending>> getSpendingByCategory({
    required DateTime startDate,
    required DateTime endDate,
    String type = 'expense',
    List<int>? categoryIds,
  }) async {
    // Aggregation query for category spending
    final amountSum = transactions.amount.sum();
    final rawQuery = selectOnly(transactions)
      ..join([
        innerJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      ])
      ..addColumns([
        categories.id,
        categories.name,
        categories.icon,
        categories.color,
        categories.type,
        amountSum,
      ])
      ..where(transactions.type.equals(type) &
          transactions.date.isBiggerOrEqualValue(startDate) &
          transactions.date.isSmallerOrEqualValue(endDate))
      ..groupBy([categories.id])
      ..orderBy([OrderingTerm.desc(amountSum)]);

    if (categoryIds != null && categoryIds.isNotEmpty) {
      rawQuery.where(transactions.categoryId.isIn(categoryIds));
    }

    final results = await rawQuery.get();
    return results.map((row) {
      return CategorySpending(
        category: Category(
          id: row.read(categories.id)!,
          name: row.read(categories.name)!,
          icon: row.read(categories.icon)!,
          color: row.read(categories.color)!,
          type: row.read(categories.type)!,
          budgetLimit: null,
          parentId: null,
          sortOrder: 0,
          isArchived: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
        totalAmount: row.read(amountSum) ?? 0.0,
      );
    }).toList();
  }

  Future<Map<String, double>> getMonthlyTotals({
    required int year,
    required String type,
    List<int>? categoryIds,
  }) async {
    final startDate = DateTime(year, 1, 1);
    final endDate = DateTime(year, 12, 31, 23, 59, 59);

    final query = select(transactions)
      ..where((t) {
        var condition = t.type.equals(type) &
            t.date.isBiggerOrEqualValue(startDate) &
            t.date.isSmallerOrEqualValue(endDate);
        if (categoryIds != null && categoryIds.isNotEmpty) {
          condition = condition & t.categoryId.isIn(categoryIds);
        }
        return condition;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.date)]);

    final txns = await query.get();
    final monthlyMap = <String, double>{};

    for (final txn in txns) {
      final monthKey = '${txn.date.year}-${txn.date.month.toString().padLeft(2, '0')}';
      monthlyMap[monthKey] = (monthlyMap[monthKey] ?? 0) + txn.amount;
    }

    return monthlyMap;
  }

  Future<Map<String, double>> getDailyTotals({
    required DateTime startDate,
    required DateTime endDate,
    required String type,
    List<int>? categoryIds,
  }) async {
    final query = select(transactions)
      ..where((t) {
        var condition = t.type.equals(type) &
            t.date.isBiggerOrEqualValue(startDate) &
            t.date.isSmallerOrEqualValue(endDate);
        if (categoryIds != null && categoryIds.isNotEmpty) {
          condition = condition & t.categoryId.isIn(categoryIds);
        }
        return condition;
      })
      ..orderBy([(t) => OrderingTerm.asc(t.date)]);

    final txns = await query.get();
    final dailyMap = <String, double>{};

    for (final txn in txns) {
      final dayKey = '${txn.date.year}-${txn.date.month.toString().padLeft(2, '0')}-${txn.date.day.toString().padLeft(2, '0')}';
      dailyMap[dayKey] = (dailyMap[dayKey] ?? 0) + txn.amount;
    }

    return dailyMap;
  }
}

