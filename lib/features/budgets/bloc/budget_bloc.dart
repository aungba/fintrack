import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart' show Value;
import '../../../data/database/app_database.dart';
import '../../../data/daos/budget_dao.dart';
import '../../../data/daos/transaction_dao.dart';

// Events
abstract class BudgetEvent extends Equatable {
  const BudgetEvent();
  @override
  List<Object?> get props => [];
}

class LoadBudgets extends BudgetEvent {}

class AddBudget extends BudgetEvent {
  final int categoryId;
  final double amount;
  final String period;
  final DateTime startDate;
  final DateTime? endDate;

  const AddBudget({
    required this.categoryId,
    required this.amount,
    required this.period,
    required this.startDate,
    this.endDate,
  });
  
  @override
  List<Object?> get props => [categoryId, amount, period, startDate, endDate];
}

class DeleteBudget extends BudgetEvent {
  final int id;
  const DeleteBudget(this.id);
  @override
  List<Object?> get props => [id];
}

class _BudgetsUpdated extends BudgetEvent {
  final List<BudgetWithCategory> budgets;
  const _BudgetsUpdated(this.budgets);
  @override
  List<Object?> get props => [budgets];
}

// State
class BudgetProgress extends Equatable {
  final BudgetWithCategory data;
  final double spent;

  const BudgetProgress(this.data, this.spent);

  double get percentage => amount == 0 ? 0 : (spent / amount).clamp(0.0, 1.0);
  double get amount => data.budget.amount;

  @override
  List<Object?> get props => [data, spent];
}

class BudgetState extends Equatable {
  final List<BudgetProgress> budgets;
  final bool isLoading;
  final String? error;

  const BudgetState({
    this.budgets = const [],
    this.isLoading = false,
    this.error,
  });

  BudgetState copyWith({
    List<BudgetProgress>? budgets,
    bool? isLoading,
    String? error,
  }) {
    return BudgetState(
      budgets: budgets ?? this.budgets,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [budgets, isLoading, error];
}

// Bloc
class BudgetBloc extends Bloc<BudgetEvent, BudgetState> {
  final BudgetDao _budgetDao;
  final TransactionDao _transactionDao;

  BudgetBloc(this._budgetDao, this._transactionDao) : super(const BudgetState()) {
    on<LoadBudgets>(_onLoadBudgets);
    on<_BudgetsUpdated>(_onBudgetsUpdated);
    on<AddBudget>(_onAddBudget);
    on<DeleteBudget>(_onDeleteBudget);
  }

  Future<void> _onLoadBudgets(LoadBudgets event, Emitter<BudgetState> emit) async {
    emit(state.copyWith(isLoading: true));
    await emit.forEach<List<BudgetWithCategory>>(
      _budgetDao.watchActiveBudgets(),
      onData: (budgets) {
        add(_BudgetsUpdated(budgets));
        return state; 
      },
      onError: (e, s) => state.copyWith(error: e.toString(), isLoading: false),
    );
  }
  
  Future<void> _onBudgetsUpdated(_BudgetsUpdated event, Emitter<BudgetState> emit) async {
    final List<BudgetProgress> progressList = [];
    for (final b in event.budgets) {
      double spent = 0;
      final endDate = b.budget.endDate ?? DateTime(2099);
      final spendings = await _transactionDao.getSpendingByCategory(
         startDate: b.budget.startDate,
         endDate: endDate,
         categoryIds: [b.budget.categoryId],
      );
      if (spendings.isNotEmpty) {
        spent = spendings.first.totalAmount;
      }
      progressList.add(BudgetProgress(b, spent));
    }
    emit(state.copyWith(budgets: progressList, isLoading: false));
  }

  Future<void> _onAddBudget(AddBudget event, Emitter<BudgetState> emit) async {
    try {
      await _budgetDao.insertBudget(BudgetsCompanion(
        categoryId: Value(event.categoryId),
        amount: Value(event.amount),
        period: Value(event.period),
        startDate: Value(event.startDate),
        endDate: Value(event.endDate),
      ));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onDeleteBudget(DeleteBudget event, Emitter<BudgetState> emit) async {
    try {
      await _budgetDao.deleteBudget(event.id);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
