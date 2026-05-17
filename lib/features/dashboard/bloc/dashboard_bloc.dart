import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../data/database/app_database.dart';
import '../../../data/daos/account_dao.dart';
import '../../../data/daos/transaction_dao.dart';

// Events
abstract class DashboardEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadDashboard extends DashboardEvent {}

class RefreshDashboard extends DashboardEvent {}

// State
class DashboardState extends Equatable {
  final bool isLoading;
  final double totalBalance;
  final double monthlyIncome;
  final double monthlyExpense;
  final List<AccountWithCurrency> accounts;
  final List<TransactionWithDetails> recentTransactions;
  final String? error;

  const DashboardState({
    this.isLoading = true,
    this.totalBalance = 0,
    this.monthlyIncome = 0,
    this.monthlyExpense = 0,
    this.accounts = const [],
    this.recentTransactions = const [],
    this.error,
  });

  DashboardState copyWith({
    bool? isLoading,
    double? totalBalance,
    double? monthlyIncome,
    double? monthlyExpense,
    List<AccountWithCurrency>? accounts,
    List<TransactionWithDetails>? recentTransactions,
    String? error,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      totalBalance: totalBalance ?? this.totalBalance,
      monthlyIncome: monthlyIncome ?? this.monthlyIncome,
      monthlyExpense: monthlyExpense ?? this.monthlyExpense,
      accounts: accounts ?? this.accounts,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        totalBalance,
        monthlyIncome,
        monthlyExpense,
        accounts,
        recentTransactions,
        error,
      ];
}

// BLoC
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final AppDatabase database;

  DashboardBloc({required this.database}) : super(const DashboardState()) {
    on<LoadDashboard>(_onLoadDashboard);
    on<RefreshDashboard>(_onRefreshDashboard);
  }

  Future<void> _onLoadDashboard(
      LoadDashboard event, Emitter<DashboardState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      await _loadData(emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onRefreshDashboard(
      RefreshDashboard event, Emitter<DashboardState> emit) async {
    try {
      await _loadData(emit);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _loadData(Emitter<DashboardState> emit) async {
    final accountDao = database.accountDao;
    final transactionDao = database.transactionDao;

    // Get accounts with balances
    final accounts = await accountDao.watchAccountsWithCurrency().first;

    // Calculate total balance (converted to base currency)
    final baseCurrency = await database.currencyDao.getBaseCurrency();
    double totalBalance = 0;
    for (final acc in accounts) {
      if (acc.currency.id == baseCurrency.id) {
        totalBalance += acc.currentBalance;
      } else {
        totalBalance +=
            acc.currentBalance * (acc.currency.exchangeRate / baseCurrency.exchangeRate);
      }
    }

    // Get monthly totals
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    final monthlyIncome = await transactionDao.getTotalByType(
        'income', startDate: monthStart, endDate: monthEnd);
    final monthlyExpense = await transactionDao.getTotalByType(
        'expense', startDate: monthStart, endDate: monthEnd);

    // Get recent transactions
    final recentTxns = await transactionDao
        .watchAllTransactions(limit: 5)
        .first;

    emit(state.copyWith(
      isLoading: false,
      totalBalance: totalBalance,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      accounts: accounts,
      recentTransactions: recentTxns,
    ));
  }
}
