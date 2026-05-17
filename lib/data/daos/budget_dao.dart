import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../database/tables/budgets_table.dart';
import '../database/tables/categories_table.dart';

part 'budget_dao.g.dart';

class BudgetWithCategory {
  final Budget budget;
  final Category category;

  BudgetWithCategory(this.budget, this.category);
}

@DriftAccessor(tables: [Budgets, Categories])
class BudgetDao extends DatabaseAccessor<AppDatabase> with _$BudgetDaoMixin {
  BudgetDao(super.db);

  Stream<List<BudgetWithCategory>> watchActiveBudgets() {
    final query = select(budgets).join([
      innerJoin(categories, categories.id.equalsExp(budgets.categoryId)),
    ])
      ..where(budgets.isArchived.equals(false));

    return query.watch().map((rows) {
      return rows.map((row) {
        return BudgetWithCategory(
          row.readTable(budgets),
          row.readTable(categories),
        );
      }).toList();
    });
  }

  Future<int> insertBudget(BudgetsCompanion budget) => into(budgets).insert(budget);

  Future<bool> updateBudget(Budget budget) => update(budgets).replace(budget);

  Future<int> deleteBudget(int id) =>
      (delete(budgets)..where((t) => t.id.equals(id))).go();
}
