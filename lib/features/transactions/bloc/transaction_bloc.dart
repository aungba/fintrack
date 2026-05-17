import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../data/database/app_database.dart';
import '../../../data/daos/transaction_dao.dart';

// Events
abstract class TransactionEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadTransactions extends TransactionEvent {
  final String? type;
  final int? accountId;
  final int? categoryId;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? search;

  LoadTransactions({
    this.type,
    this.accountId,
    this.categoryId,
    this.startDate,
    this.endDate,
    this.search,
  });

  @override
  List<Object?> get props => [type, accountId, categoryId, startDate, endDate, search];
}

class AddTransaction extends TransactionEvent {
  final TransactionsCompanion transaction;
  AddTransaction(this.transaction);

  @override
  List<Object?> get props => [transaction];
}

class UpdateTransaction extends TransactionEvent {
  final Transaction transaction;
  UpdateTransaction(this.transaction);

  @override
  List<Object?> get props => [transaction];
}

class DeleteTransaction extends TransactionEvent {
  final int id;
  DeleteTransaction(this.id);

  @override
  List<Object?> get props => [id];
}

class SearchTransactions extends TransactionEvent {
  final String query;
  SearchTransactions(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterTransactions extends TransactionEvent {
  final String? type;
  final DateTime? startDate;
  final DateTime? endDate;

  FilterTransactions({this.type, this.startDate, this.endDate});

  @override
  List<Object?> get props => [type, startDate, endDate];
}

// State
class TransactionState extends Equatable {
  final bool isLoading;
  final List<TransactionWithDetails> transactions;
  final String? activeFilter; // null, 'income', 'expense'
  final String? searchQuery;
  final String? error;
  final bool isSuccess;

  const TransactionState({
    this.isLoading = true,
    this.transactions = const [],
    this.activeFilter,
    this.searchQuery,
    this.error,
    this.isSuccess = false,
  });

  // Group transactions by date
  Map<DateTime, List<TransactionWithDetails>> get groupedTransactions {
    final map = <DateTime, List<TransactionWithDetails>>{};
    for (final txn in transactions) {
      final dateKey = DateTime(
        txn.transaction.date.year,
        txn.transaction.date.month,
        txn.transaction.date.day,
      );
      map.putIfAbsent(dateKey, () => []).add(txn);
    }
    return map;
  }

  TransactionState copyWith({
    bool? isLoading,
    List<TransactionWithDetails>? transactions,
    String? activeFilter,
    String? searchQuery,
    String? error,
    bool? isSuccess,
  }) {
    return TransactionState(
      isLoading: isLoading ?? this.isLoading,
      transactions: transactions ?? this.transactions,
      activeFilter: activeFilter ?? this.activeFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      error: error,
      isSuccess: isSuccess ?? false,
    );
  }

  @override
  List<Object?> get props =>
      [isLoading, transactions, activeFilter, searchQuery, error, isSuccess];
}

// BLoC
class TransactionBloc extends Bloc<TransactionEvent, TransactionState> {
  final AppDatabase database;

  TransactionBloc({required this.database}) : super(const TransactionState()) {
    on<LoadTransactions>(_onLoad);
    on<AddTransaction>(_onAdd);
    on<UpdateTransaction>(_onUpdate);
    on<DeleteTransaction>(_onDelete);
    on<SearchTransactions>(_onSearch);
    on<FilterTransactions>(_onFilter);
  }

  Future<void> _onLoad(
      LoadTransactions event, Emitter<TransactionState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      await emit.forEach(
        database.transactionDao.watchAllTransactions(
          type: event.type,
          accountId: event.accountId,
          categoryId: event.categoryId,
          startDate: event.startDate,
          endDate: event.endDate,
          search: event.search,
        ),
        onData: (List<TransactionWithDetails> txns) {
          return state.copyWith(
            isLoading: false,
            transactions: txns,
          );
        },
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onAdd(
      AddTransaction event, Emitter<TransactionState> emit) async {
    try {
      await database.transactionDao.insertTransaction(event.transaction);
      emit(state.copyWith(isSuccess: true));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onUpdate(
      UpdateTransaction event, Emitter<TransactionState> emit) async {
    try {
      await database.transactionDao.updateTransaction(event.transaction);
      emit(state.copyWith(isSuccess: true));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onDelete(
      DeleteTransaction event, Emitter<TransactionState> emit) async {
    try {
      await database.transactionDao.deleteTransaction(event.id);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onSearch(
      SearchTransactions event, Emitter<TransactionState> emit) async {
    add(LoadTransactions(search: event.query, type: state.activeFilter));
  }

  Future<void> _onFilter(
      FilterTransactions event, Emitter<TransactionState> emit) async {
    add(LoadTransactions(
      type: event.type,
      startDate: event.startDate,
      endDate: event.endDate,
      search: state.searchQuery,
    ));
    emit(state.copyWith(activeFilter: event.type));
  }
}
