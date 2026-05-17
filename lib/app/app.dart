import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_bloc.dart';
import '../data/database/app_database.dart';
import '../features/dashboard/bloc/dashboard_bloc.dart';
import '../features/accounts/bloc/account_bloc.dart';
import '../features/categories/bloc/category_bloc.dart';
import '../features/transactions/bloc/transaction_bloc.dart';
import '../features/statistics/bloc/statistics_bloc.dart';
import '../features/budgets/bloc/budget_bloc.dart';
import '../features/goals/bloc/goal_bloc.dart';
import 'router.dart';

class FinTrackApp extends StatelessWidget {
  final AppDatabase database;

  const FinTrackApp({super.key, required this.database});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppDatabase>.value(value: database),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeBloc()),
          BlocProvider(
            create: (ctx) => DashboardBloc(database: database)
              ..add(LoadDashboard()),
          ),
          BlocProvider(
            create: (ctx) => AccountBloc(database: database)
              ..add(LoadAccounts()),
          ),
          BlocProvider(
            create: (ctx) => CategoryBloc(database: database)
              ..add(LoadCategories()),
          ),
          BlocProvider(
            create: (ctx) => TransactionBloc(database: database)
              ..add(LoadTransactions()),
          ),
          BlocProvider(
            create: (ctx) => StatisticsBloc(database: database),
          ),
          BlocProvider(
            create: (ctx) => BudgetBloc(database.budgetDao, database.transactionDao)
              ..add(LoadBudgets()),
          ),
          BlocProvider(
            create: (ctx) => GoalBloc(database.goalDao)
              ..add(LoadGoals()),
          ),
        ],
        child: BlocBuilder<ThemeBloc, ThemeState>(
          builder: (context, themeState) {
            return MaterialApp.router(
              title: 'FinTrack',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: themeState.themeMode,
              routerConfig: router,
            );
          },
        ),
      ),
    );
  }
}
