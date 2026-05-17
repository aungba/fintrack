import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../data/database/app_database.dart';
import '../../../data/daos/transaction_dao.dart';

// View modes
enum StatisticsViewMode { monthly, weekly, daily }

// Events
abstract class StatisticsEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadStatistics extends StatisticsEvent {
  final DateTime month;
  LoadStatistics({required this.month});

  @override
  List<Object?> get props => [month];
}

class ChangeMonth extends StatisticsEvent {
  final DateTime month;
  ChangeMonth(this.month);

  @override
  List<Object?> get props => [month];
}

class ChangeViewMode extends StatisticsEvent {
  final StatisticsViewMode viewMode;
  ChangeViewMode(this.viewMode);

  @override
  List<Object?> get props => [viewMode];
}

class NavigatePeriod extends StatisticsEvent {
  final int direction; // -1 or +1
  NavigatePeriod(this.direction);

  @override
  List<Object?> get props => [direction];
}

class ToggleCategoryFilter extends StatisticsEvent {
  final int categoryId;
  ToggleCategoryFilter(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}

class ClearCategoryFilter extends StatisticsEvent {}

// State
class StatisticsState extends Equatable {
  final bool isLoading;
  final StatisticsViewMode viewMode;
  final DateTime selectedDate;
  final double totalIncome;
  final double totalExpense;
  final Map<String, double> chartIncome;
  final Map<String, double> chartExpense;
  final List<CategorySpending> categorySpending;
  final List<Category> allCategories; // for the filter UI
  final Set<int> selectedCategoryIds; // empty = show all
  final String? error;
  final DateTime periodStart;
  final DateTime periodEnd;

  StatisticsState({
    this.isLoading = true,
    this.viewMode = StatisticsViewMode.monthly,
    DateTime? selectedDate,
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.chartIncome = const {},
    this.chartExpense = const {},
    this.categorySpending = const [],
    this.allCategories = const [],
    this.selectedCategoryIds = const {},
    this.error,
    DateTime? periodStart,
    DateTime? periodEnd,
  })  : selectedDate = selectedDate ?? DateTime.now(),
        periodStart = periodStart ?? DateTime.now(),
        periodEnd = periodEnd ?? DateTime.now();

  // Backward compat
  DateTime get selectedMonth => selectedDate;
  Map<String, double> get monthlyIncome => chartIncome;
  Map<String, double> get monthlyExpense => chartExpense;

  bool get hasActiveFilter => selectedCategoryIds.isNotEmpty;

  StatisticsState copyWith({
    bool? isLoading,
    StatisticsViewMode? viewMode,
    DateTime? selectedDate,
    double? totalIncome,
    double? totalExpense,
    Map<String, double>? chartIncome,
    Map<String, double>? chartExpense,
    List<CategorySpending>? categorySpending,
    List<Category>? allCategories,
    Set<int>? selectedCategoryIds,
    String? error,
    DateTime? periodStart,
    DateTime? periodEnd,
  }) {
    return StatisticsState(
      isLoading: isLoading ?? this.isLoading,
      viewMode: viewMode ?? this.viewMode,
      selectedDate: selectedDate ?? this.selectedDate,
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      chartIncome: chartIncome ?? this.chartIncome,
      chartExpense: chartExpense ?? this.chartExpense,
      categorySpending: categorySpending ?? this.categorySpending,
      allCategories: allCategories ?? this.allCategories,
      selectedCategoryIds: selectedCategoryIds ?? this.selectedCategoryIds,
      error: error,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        viewMode,
        selectedDate,
        totalIncome,
        totalExpense,
        chartIncome,
        chartExpense,
        categorySpending,
        allCategories,
        selectedCategoryIds,
        error,
        periodStart,
        periodEnd,
      ];
}

// BLoC
class StatisticsBloc extends Bloc<StatisticsEvent, StatisticsState> {
  final AppDatabase database;

  StatisticsBloc({required this.database}) : super(StatisticsState()) {
    on<LoadStatistics>(_onLoad);
    on<ChangeMonth>(_onChangeMonth);
    on<ChangeViewMode>(_onChangeViewMode);
    on<NavigatePeriod>(_onNavigatePeriod);
    on<ToggleCategoryFilter>(_onToggleCategoryFilter);
    on<ClearCategoryFilter>(_onClearCategoryFilter);
  }

  Future<void> _onLoad(
      LoadStatistics event, Emitter<StatisticsState> emit) async {
    emit(state.copyWith(isLoading: true, selectedDate: event.month));
    try {
      await _loadData(event.month, state.viewMode, state.selectedCategoryIds, emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onChangeMonth(
      ChangeMonth event, Emitter<StatisticsState> emit) async {
    emit(state.copyWith(isLoading: true, selectedDate: event.month));
    try {
      await _loadData(event.month, state.viewMode, state.selectedCategoryIds, emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onChangeViewMode(
      ChangeViewMode event, Emitter<StatisticsState> emit) async {
    emit(state.copyWith(isLoading: true, viewMode: event.viewMode));
    try {
      await _loadData(state.selectedDate, event.viewMode, state.selectedCategoryIds, emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onNavigatePeriod(
      NavigatePeriod event, Emitter<StatisticsState> emit) async {
    final current = state.selectedDate;
    DateTime newDate;

    switch (state.viewMode) {
      case StatisticsViewMode.monthly:
        newDate = DateTime(current.year, current.month + event.direction);
        break;
      case StatisticsViewMode.weekly:
        newDate = current.add(Duration(days: 7 * event.direction));
        break;
      case StatisticsViewMode.daily:
        newDate = current.add(Duration(days: event.direction));
        break;
    }

    emit(state.copyWith(isLoading: true, selectedDate: newDate));
    try {
      await _loadData(newDate, state.viewMode, state.selectedCategoryIds, emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onToggleCategoryFilter(
      ToggleCategoryFilter event, Emitter<StatisticsState> emit) async {
    final updated = Set<int>.from(state.selectedCategoryIds);
    if (updated.contains(event.categoryId)) {
      updated.remove(event.categoryId);
    } else {
      updated.add(event.categoryId);
    }
    emit(state.copyWith(isLoading: true, selectedCategoryIds: updated));
    try {
      await _loadData(state.selectedDate, state.viewMode, updated, emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onClearCategoryFilter(
      ClearCategoryFilter event, Emitter<StatisticsState> emit) async {
    emit(state.copyWith(isLoading: true, selectedCategoryIds: const {}));
    try {
      await _loadData(state.selectedDate, state.viewMode, const {}, emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  /// Compute date range based on view mode
  static ({DateTime start, DateTime end}) _getDateRange(
      DateTime date, StatisticsViewMode mode) {
    switch (mode) {
      case StatisticsViewMode.monthly:
        final start = DateTime(date.year, date.month, 1);
        final end = DateTime(date.year, date.month + 1, 0, 23, 59, 59);
        return (start: start, end: end);
      case StatisticsViewMode.weekly:
        final weekday = date.weekday; // 1=Mon, 7=Sun
        final start = DateTime(date.year, date.month, date.day - (weekday - 1));
        final end = DateTime(start.year, start.month, start.day + 6, 23, 59, 59);
        return (start: start, end: end);
      case StatisticsViewMode.daily:
        final start = DateTime(date.year, date.month, date.day);
        final end = DateTime(date.year, date.month, date.day, 23, 59, 59);
        return (start: start, end: end);
    }
  }

  Future<void> _loadData(DateTime date, StatisticsViewMode viewMode,
      Set<int> categoryIds, Emitter<StatisticsState> emit) async {
    final txnDao = database.transactionDao;
    final range = _getDateRange(date, viewMode);

    // Load all categories for filter UI (only once or if empty)
    List<Category> allCategories = state.allCategories;
    if (allCategories.isEmpty) {
      allCategories = await database.categoryDao.getAllCategories();
    }

    // Convert categoryIds to list (null means no filter)
    final catFilter = categoryIds.isNotEmpty ? categoryIds.toList() : null;

    // Totals for the period
    final income = await txnDao.getTotalByType('income',
        startDate: range.start, endDate: range.end, categoryIds: catFilter);
    final expense = await txnDao.getTotalByType('expense',
        startDate: range.start, endDate: range.end, categoryIds: catFilter);

    // Category spending for the period
    final spending = await txnDao.getSpendingByCategory(
      startDate: range.start,
      endDate: range.end,
      categoryIds: catFilter,
    );

    // Chart data depends on view mode
    Map<String, double> chartIncome;
    Map<String, double> chartExpense;

    switch (viewMode) {
      case StatisticsViewMode.monthly:
        chartIncome = await txnDao.getMonthlyTotals(
            year: date.year, type: 'income', categoryIds: catFilter);
        chartExpense = await txnDao.getMonthlyTotals(
            year: date.year, type: 'expense', categoryIds: catFilter);
        break;
      case StatisticsViewMode.weekly:
        chartIncome = await txnDao.getDailyTotals(
            startDate: range.start, endDate: range.end, type: 'income',
            categoryIds: catFilter);
        chartExpense = await txnDao.getDailyTotals(
            startDate: range.start, endDate: range.end, type: 'expense',
            categoryIds: catFilter);
        break;
      case StatisticsViewMode.daily:
        // Show last 7 days for context in the chart
        final weekStart = date.subtract(const Duration(days: 6));
        final weekEnd = DateTime(date.year, date.month, date.day, 23, 59, 59);
        chartIncome = await txnDao.getDailyTotals(
            startDate: weekStart, endDate: weekEnd, type: 'income',
            categoryIds: catFilter);
        chartExpense = await txnDao.getDailyTotals(
            startDate: weekStart, endDate: weekEnd, type: 'expense',
            categoryIds: catFilter);
        break;
    }

    emit(state.copyWith(
      isLoading: false,
      totalIncome: income,
      totalExpense: expense,
      chartIncome: chartIncome,
      chartExpense: chartExpense,
      categorySpending: spending,
      allCategories: allCategories,
      periodStart: range.start,
      periodEnd: range.end,
    ));
  }
}
