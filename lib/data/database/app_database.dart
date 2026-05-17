import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import 'tables/currencies_table.dart';
import 'tables/accounts_table.dart';
import 'tables/categories_table.dart';
import 'tables/transactions_table.dart';
import 'tables/budgets_table.dart';
import 'tables/goals_table.dart';
import '../daos/currency_dao.dart';
import '../daos/account_dao.dart';
import '../daos/category_dao.dart';
import '../daos/transaction_dao.dart';
import '../daos/budget_dao.dart';
import '../daos/goal_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Currencies, Accounts, Categories, Transactions, Budgets, Goals],
  daos: [CurrencyDao, AccountDao, CategoryDao, TransactionDao, BudgetDao, GoalDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _seedData();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.createTable(budgets);
          await m.createTable(goals);
        }
      },
    );
  }

  Future<void> _seedData() async {
    // Seed default currencies
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'MMK', name: 'Myanmar Kyat', symbol: 'Ks',
      exchangeRate: const Value(1.0), isBase: const Value(true),
    ));
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'USD', name: 'US Dollar', symbol: '\$',
      exchangeRate: const Value(2100.0),
    ));
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'SGD', name: 'Singapore Dollar', symbol: 'S\$',
      exchangeRate: const Value(1570.0),
    ));
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'THB', name: 'Thai Baht', symbol: '฿',
      exchangeRate: const Value(60.0),
    ));
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'EUR', name: 'Euro', symbol: '€',
      exchangeRate: const Value(2300.0),
    ));
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'GBP', name: 'British Pound', symbol: '£',
      exchangeRate: const Value(2650.0),
    ));
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'JPY', name: 'Japanese Yen', symbol: '¥',
      exchangeRate: const Value(14.0),
    ));
    await into(currencies).insert(CurrenciesCompanion.insert(
      code: 'CNY', name: 'Chinese Yuan', symbol: '¥',
      exchangeRate: const Value(290.0),
    ));

    // Seed default expense categories
    final expenseCategories = [
      ('🍕', 'Food & Dining', 0xFFFF9800),
      ('🚗', 'Transportation', 0xFF2196F3),
      ('🏠', 'Housing & Rent', 0xFF9C27B0),
      ('💡', 'Utilities', 0xFFFFEB3B),
      ('🛒', 'Shopping', 0xFFE91E63),
      ('🎬', 'Entertainment', 0xFF00BCD4),
      ('💊', 'Healthcare', 0xFF4CAF50),
      ('📚', 'Education', 0xFF3F51B5),
      ('✈️', 'Travel', 0xFF009688),
      ('🎁', 'Gifts & Donations', 0xFFFF5722),
      ('📱', 'Subscriptions', 0xFF607D8B),
      ('🔧', 'Miscellaneous', 0xFF795548),
    ];

    for (var i = 0; i < expenseCategories.length; i++) {
      final (icon, name, color) = expenseCategories[i];
      await into(categories).insert(CategoriesCompanion.insert(
        name: name,
        type: 'expense',
        icon: Value(icon),
        color: Value(color),
        sortOrder: Value(i),
      ));
    }

    // Seed default income categories
    final incomeCategories = [
      ('💼', 'Salary', 0xFF4CAF50),
      ('💻', 'Freelance', 0xFF2196F3),
      ('📈', 'Investments', 0xFF9C27B0),
      ('🎁', 'Gifts Received', 0xFFFF9800),
      ('💰', 'Side Income', 0xFF00BCD4),
      ('🔄', 'Refunds', 0xFF607D8B),
    ];

    for (var i = 0; i < incomeCategories.length; i++) {
      final (icon, name, color) = incomeCategories[i];
      await into(categories).insert(CategoriesCompanion.insert(
        name: name,
        type: 'income',
        icon: Value(icon),
        color: Value(color),
        sortOrder: Value(i),
      ));
    }
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'fintrack.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
