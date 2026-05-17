import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../data/database/app_database.dart';
import '../../../data/daos/account_dao.dart';

// Events
abstract class AccountEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadAccounts extends AccountEvent {}

class AddAccount extends AccountEvent {
  final AccountsCompanion account;
  AddAccount(this.account);

  @override
  List<Object?> get props => [account];
}

class UpdateAccount extends AccountEvent {
  final Account account;
  UpdateAccount(this.account);

  @override
  List<Object?> get props => [account];
}

class ArchiveAccount extends AccountEvent {
  final int id;
  ArchiveAccount(this.id);

  @override
  List<Object?> get props => [id];
}

class DeleteAccount extends AccountEvent {
  final int id;
  DeleteAccount(this.id);

  @override
  List<Object?> get props => [id];
}

// State
class AccountState extends Equatable {
  final bool isLoading;
  final List<AccountWithCurrency> accounts;
  final double totalNetWorth;
  final String? error;
  final bool isSuccess;

  const AccountState({
    this.isLoading = true,
    this.accounts = const [],
    this.totalNetWorth = 0,
    this.error,
    this.isSuccess = false,
  });

  AccountState copyWith({
    bool? isLoading,
    List<AccountWithCurrency>? accounts,
    double? totalNetWorth,
    String? error,
    bool? isSuccess,
  }) {
    return AccountState(
      isLoading: isLoading ?? this.isLoading,
      accounts: accounts ?? this.accounts,
      totalNetWorth: totalNetWorth ?? this.totalNetWorth,
      error: error,
      isSuccess: isSuccess ?? false,
    );
  }

  @override
  List<Object?> get props => [isLoading, accounts, totalNetWorth, error, isSuccess];
}

// BLoC
class AccountBloc extends Bloc<AccountEvent, AccountState> {
  final AppDatabase database;

  AccountBloc({required this.database}) : super(const AccountState()) {
    on<LoadAccounts>(_onLoad);
    on<AddAccount>(_onAdd);
    on<UpdateAccount>(_onUpdate);
    on<ArchiveAccount>(_onArchive);
    on<DeleteAccount>(_onDelete);
  }

  Future<void> _onLoad(LoadAccounts event, Emitter<AccountState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      await emit.forEach(
        database.accountDao.watchAccountsWithCurrency(),
        onData: (List<AccountWithCurrency> accounts) {
          double netWorth = 0;
          for (final acc in accounts) {
            // Convert all balances to base currency
            // exchangeRate represents how much 1 unit costs in base currency
            netWorth += acc.currentBalance / acc.currency.exchangeRate;
          }
          return state.copyWith(
            isLoading: false,
            accounts: accounts,
            totalNetWorth: netWorth,
          );
        },
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onAdd(AddAccount event, Emitter<AccountState> emit) async {
    try {
      await database.accountDao.insertAccount(event.account);
      emit(state.copyWith(isSuccess: true));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onUpdate(UpdateAccount event, Emitter<AccountState> emit) async {
    try {
      await database.accountDao.updateAccount(event.account);
      emit(state.copyWith(isSuccess: true));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onArchive(ArchiveAccount event, Emitter<AccountState> emit) async {
    try {
      await database.accountDao.archiveAccount(event.id);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onDelete(DeleteAccount event, Emitter<AccountState> emit) async {
    try {
      await database.accountDao.deleteAccount(event.id);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
