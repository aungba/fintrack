import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:drift/drift.dart' show Value;
import '../../../data/database/app_database.dart';
import '../../../data/daos/goal_dao.dart';

// Events
abstract class GoalEvent extends Equatable {
  const GoalEvent();
  @override
  List<Object?> get props => [];
}

class LoadGoals extends GoalEvent {}

class AddGoal extends GoalEvent {
  final String name;
  final double targetAmount;
  final double currentAmount;
  final DateTime? deadlineDate;
  final String? icon;
  final int? color;

  const AddGoal({
    required this.name,
    required this.targetAmount,
    this.currentAmount = 0.0,
    this.deadlineDate,
    this.icon,
    this.color,
  });
  
  @override
  List<Object?> get props => [name, targetAmount, currentAmount, deadlineDate, icon, color];
}

class UpdateGoalProgress extends GoalEvent {
  final Goal goal;
  final double addedAmount;
  const UpdateGoalProgress(this.goal, this.addedAmount);
  @override
  List<Object?> get props => [goal, addedAmount];
}

class DeleteGoal extends GoalEvent {
  final int id;
  const DeleteGoal(this.id);
  @override
  List<Object?> get props => [id];
}

// State
class GoalState extends Equatable {
  final List<Goal> goals;
  final bool isLoading;
  final String? error;

  const GoalState({
    this.goals = const [],
    this.isLoading = false,
    this.error,
  });

  GoalState copyWith({
    List<Goal>? goals,
    bool? isLoading,
    String? error,
  }) {
    return GoalState(
      goals: goals ?? this.goals,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [goals, isLoading, error];
}

// Bloc
class GoalBloc extends Bloc<GoalEvent, GoalState> {
  final GoalDao _goalDao;

  GoalBloc(this._goalDao) : super(const GoalState()) {
    on<LoadGoals>(_onLoadGoals);
    on<AddGoal>(_onAddGoal);
    on<UpdateGoalProgress>(_onUpdateGoalProgress);
    on<DeleteGoal>(_onDeleteGoal);
  }

  Future<void> _onLoadGoals(LoadGoals event, Emitter<GoalState> emit) async {
    emit(state.copyWith(isLoading: true));
    await emit.forEach<List<Goal>>(
      _goalDao.watchActiveGoals(),
      onData: (goals) => state.copyWith(goals: goals, isLoading: false),
      onError: (e, s) => state.copyWith(error: e.toString(), isLoading: false),
    );
  }

  Future<void> _onAddGoal(AddGoal event, Emitter<GoalState> emit) async {
    try {
      await _goalDao.insertGoal(GoalsCompanion(
        name: Value(event.name),
        targetAmount: Value(event.targetAmount),
        currentAmount: Value(event.currentAmount),
        deadlineDate: Value(event.deadlineDate),
        icon: Value(event.icon),
        color: Value(event.color),
      ));
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
  
  Future<void> _onUpdateGoalProgress(UpdateGoalProgress event, Emitter<GoalState> emit) async {
    try {
      final updatedGoal = event.goal.copyWith(
        currentAmount: event.goal.currentAmount + event.addedAmount,
      );
      await _goalDao.updateGoal(updatedGoal);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onDeleteGoal(DeleteGoal event, Emitter<GoalState> emit) async {
    try {
      await _goalDao.deleteGoal(event.id);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }
}
