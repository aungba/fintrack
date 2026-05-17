import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../data/database/app_database.dart';

// Events
abstract class CategoryEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadCategories extends CategoryEvent {}

class AddCategory extends CategoryEvent {
  final CategoriesCompanion category;
  AddCategory(this.category);

  @override
  List<Object?> get props => [category];
}

class UpdateCategory extends CategoryEvent {
  final Category category;
  UpdateCategory(this.category);

  @override
  List<Object?> get props => [category];
}

class DeleteCategory extends CategoryEvent {
  final int id;
  DeleteCategory(this.id);

  @override
  List<Object?> get props => [id];
}

// State
class CategoryState extends Equatable {
  final bool isLoading;
  final List<Category> expenseCategories;
  final List<Category> incomeCategories;
  final String? error;
  final bool isSuccess;

  const CategoryState({
    this.isLoading = true,
    this.expenseCategories = const [],
    this.incomeCategories = const [],
    this.error,
    this.isSuccess = false,
  });

  CategoryState copyWith({
    bool? isLoading,
    List<Category>? expenseCategories,
    List<Category>? incomeCategories,
    String? error,
    bool? isSuccess,
  }) {
    return CategoryState(
      isLoading: isLoading ?? this.isLoading,
      expenseCategories: expenseCategories ?? this.expenseCategories,
      incomeCategories: incomeCategories ?? this.incomeCategories,
      error: error,
      isSuccess: isSuccess ?? false,
    );
  }

  @override
  List<Object?> get props =>
      [isLoading, expenseCategories, incomeCategories, error, isSuccess];
}

// BLoC
class CategoryBloc extends Bloc<CategoryEvent, CategoryState> {
  final AppDatabase database;

  CategoryBloc({required this.database}) : super(const CategoryState()) {
    on<LoadCategories>(_onLoad);
    on<AddCategory>(_onAdd);
    on<UpdateCategory>(_onUpdate);
    on<DeleteCategory>(_onDelete);
  }

  Future<void> _onLoad(LoadCategories event, Emitter<CategoryState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      final allCategories = await database.categoryDao.getAllCategories();
      final expense = allCategories.where((c) => c.type == 'expense').toList();
      final income = allCategories.where((c) => c.type == 'income').toList();
      emit(state.copyWith(
        isLoading: false,
        expenseCategories: expense,
        incomeCategories: income,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<void> _onAdd(AddCategory event, Emitter<CategoryState> emit) async {
    try {
      await database.categoryDao.insertCategory(event.category);
      emit(state.copyWith(isSuccess: true));
      add(LoadCategories());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onUpdate(UpdateCategory event, Emitter<CategoryState> emit) async {
    try {
      await database.categoryDao.updateCategory(event.category);
      emit(state.copyWith(isSuccess: true));
      add(LoadCategories());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onDelete(DeleteCategory event, Emitter<CategoryState> emit) async {
    try {
      await database.categoryDao.archiveCategory(event.id);
      add(LoadCategories());
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
