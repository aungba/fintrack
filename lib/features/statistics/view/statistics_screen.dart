import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../bloc/statistics_bloc.dart';

class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Trigger load on first build
    final bloc = context.read<StatisticsBloc>();
    if (bloc.state.isLoading && bloc.state.categorySpending.isEmpty) {
      bloc.add(LoadStatistics(month: DateTime.now()));
    }

    return Scaffold(
      body: BlocBuilder<StatisticsBloc, StatisticsState>(
        builder: (context, state) {
          return CustomScrollView(
            slivers: [
              // View mode selector
              SliverToBoxAdapter(
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: _ViewModeSelector(
                      currentMode: state.viewMode,
                      isDark: isDark,
                      onChanged: (mode) {
                        context
                            .read<StatisticsBloc>()
                            .add(ChangeViewMode(mode));
                      },
                    ),
                  ),
                ),
              ),

              // Period navigator
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: _PeriodNavigator(
                    state: state,
                    isDark: isDark,
                  ),
                ),
              ),

              // Income vs Expense summary
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          label: 'Income',
                          amount: state.totalIncome,
                          color: AppColors.income,
                          icon: Icons.arrow_downward_rounded,
                          isDark: isDark,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          label: 'Expense',
                          amount: state.totalExpense,
                          color: AppColors.expense,
                          icon: Icons.arrow_upward_rounded,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Category filter
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: _CategoryFilter(
                    allCategories: state.allCategories,
                    selectedIds: state.selectedCategoryIds,
                    isDark: isDark,
                  ),
                ),
              ),

              // Chart
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: _AdaptiveChart(
                    state: state,
                    isDark: isDark,
                  ),
                ),
              ),

              // Category breakdown
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: _CategoryBreakdown(
                    spending: state.categorySpending,
                    totalExpense: state.totalExpense,
                    isDark: isDark,
                    viewMode: state.viewMode,
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          );
        },
      ),
    );
  }
}

// ─── VIEW MODE SELECTOR ──────────────────────────────────────

class _ViewModeSelector extends StatelessWidget {
  final StatisticsViewMode currentMode;
  final bool isDark;
  final ValueChanged<StatisticsViewMode> onChanged;

  const _ViewModeSelector({
    required this.currentMode,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Row(
        children: StatisticsViewMode.values.map((mode) {
          final isSelected = mode == currentMode;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  _modeLabel(mode),
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : (isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary),
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _modeLabel(StatisticsViewMode mode) {
    switch (mode) {
      case StatisticsViewMode.daily:
        return 'Daily';
      case StatisticsViewMode.weekly:
        return 'Weekly';
      case StatisticsViewMode.monthly:
        return 'Monthly';
    }
  }
}

// ─── PERIOD NAVIGATOR ──────────────────────────────────────

class _PeriodNavigator extends StatelessWidget {
  final StatisticsState state;
  final bool isDark;

  const _PeriodNavigator({required this.state, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.accent],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left_rounded, color: Colors.white),
            onPressed: () {
              context.read<StatisticsBloc>().add(NavigatePeriod(-1));
            },
          ),
          Column(
            children: [
              Text(
                _periodTitle(state),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (state.viewMode == StatisticsViewMode.weekly)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    _weekSubtitle(state),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right_rounded, color: Colors.white),
            onPressed: () {
              context.read<StatisticsBloc>().add(NavigatePeriod(1));
            },
          ),
        ],
      ),
    );
  }

  String _periodTitle(StatisticsState state) {
    switch (state.viewMode) {
      case StatisticsViewMode.monthly:
        return DateFormat.yMMMM().format(state.selectedDate);
      case StatisticsViewMode.weekly:
        return 'Week ${_weekNumber(state.selectedDate)}';
      case StatisticsViewMode.daily:
        return DateFormat.yMMMEd().format(state.selectedDate);
    }
  }

  String _weekSubtitle(StatisticsState state) {
    return '${DateFormat.MMMd().format(state.periodStart)} — ${DateFormat.MMMd().format(state.periodEnd)}';
  }

  int _weekNumber(DateTime date) {
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final dayOfYear = date.difference(firstDayOfYear).inDays;
    return ((dayOfYear + firstDayOfYear.weekday - 1) / 7).ceil();
  }
}

// ─── CATEGORY FILTER ──────────────────────────────────────

class _CategoryFilter extends StatelessWidget {
  final List<Category> allCategories;
  final Set<int> selectedIds;
  final bool isDark;

  const _CategoryFilter({
    required this.allCategories,
    required this.selectedIds,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    if (allCategories.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final hasFilter = selectedIds.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.filter_list_rounded,
                size: 16,
                color: hasFilter
                    ? AppColors.primary
                    : theme.textTheme.bodySmall?.color),
            const SizedBox(width: 6),
            Text(
              'Filter by Category',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: hasFilter ? AppColors.primary : null,
              ),
            ),
            if (hasFilter) ...[
              const Spacer(),
              GestureDetector(
                onTap: () {
                  context.read<StatisticsBloc>().add(ClearCategoryFilter());
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Clear',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: allCategories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = allCategories[index];
              final isSelected = selectedIds.contains(cat.id);
              return GestureDetector(
                onTap: () {
                  context
                      .read<StatisticsBloc>()
                      .add(ToggleCategoryFilter(cat.id));
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Color(cat.color).withValues(alpha: 0.2)
                        : (isDark
                            ? AppColors.darkCard
                            : AppColors.lightCard),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? Color(cat.color)
                          : (isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(cat.icon, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Text(
                        cat.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: isSelected
                              ? Color(cat.color)
                              : theme.textTheme.bodySmall?.color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── ADAPTIVE CHART ──────────────────────────────────────

class _AdaptiveChart extends StatelessWidget {
  final StatisticsState state;
  final bool isDark;

  const _AdaptiveChart({required this.state, required this.isDark});

  @override
  Widget build(BuildContext context) {
    switch (state.viewMode) {
      case StatisticsViewMode.monthly:
        return _MonthlyBarChart(
          monthlyIncome: state.chartIncome,
          monthlyExpense: state.chartExpense,
          selectedDate: state.selectedDate,
          isDark: isDark,
        );
      case StatisticsViewMode.weekly:
        return _WeeklyBarChart(
          dailyIncome: state.chartIncome,
          dailyExpense: state.chartExpense,
          periodStart: state.periodStart,
          isDark: isDark,
        );
      case StatisticsViewMode.daily:
        return _DailyBarChart(
          dailyIncome: state.chartIncome,
          dailyExpense: state.chartExpense,
          selectedDate: state.selectedDate,
          isDark: isDark,
        );
    }
  }
}

// ─── MONTHLY BAR CHART ──────────────────────────────────────

class _MonthlyBarChart extends StatelessWidget {
  final Map<String, double> monthlyIncome;
  final Map<String, double> monthlyExpense;
  final DateTime selectedDate;
  final bool isDark;

  const _MonthlyBarChart({
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.selectedDate,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Get last 6 months
    final months = List.generate(6, (i) {
      final d = DateTime(selectedDate.year, selectedDate.month - 5 + i);
      return '${d.year}-${d.month.toString().padLeft(2, '0')}';
    });

    final maxY = [...monthlyIncome.values, ...monthlyExpense.values]
            .fold<double>(0, (a, b) => a > b ? a : b) *
        1.2;

    return _ChartContainer(
      title: 'Income vs Expense',
      isDark: isDark,
      child: Column(
        children: [
          Row(
            children: [
              _Legend(color: AppColors.income, label: 'Income'),
              const SizedBox(width: 16),
              _Legend(color: AppColors.expense, label: 'Expense'),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: maxY > 0 ? maxY : 100,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= months.length) {
                          return const SizedBox.shrink();
                        }
                        final parts = months[idx].split('-');
                        final monthNum = int.parse(parts[1]);
                        return Text(
                          DateFormat.MMM().format(DateTime(2024, monthNum)),
                          style: theme.textTheme.bodySmall
                              ?.copyWith(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barGroups: List.generate(months.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: monthlyIncome[months[i]] ?? 0,
                        color: AppColors.income,
                        width: 12,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                      BarChartRodData(
                        toY: monthlyExpense[months[i]] ?? 0,
                        color: AppColors.expense,
                        width: 12,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── WEEKLY BAR CHART ──────────────────────────────────────

class _WeeklyBarChart extends StatelessWidget {
  final Map<String, double> dailyIncome;
  final Map<String, double> dailyExpense;
  final DateTime periodStart;
  final bool isDark;

  const _WeeklyBarChart({
    required this.dailyIncome,
    required this.dailyExpense,
    required this.periodStart,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    // Generate 7 day keys
    final days = List.generate(7, (i) {
      final d = periodStart.add(Duration(days: i));
      return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    });

    final maxY = [...dailyIncome.values, ...dailyExpense.values]
            .fold<double>(0, (a, b) => a > b ? a : b) *
        1.2;

    return _ChartContainer(
      title: 'Daily Breakdown',
      isDark: isDark,
      child: Column(
        children: [
          Row(
            children: [
              _Legend(color: AppColors.income, label: 'Income'),
              const SizedBox(width: 16),
              _Legend(color: AppColors.expense, label: 'Expense'),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: maxY > 0 ? maxY : 100,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= dayLabels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            dayLabels[idx],
                            style: theme.textTheme.bodySmall
                                ?.copyWith(fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barGroups: List.generate(7, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: dailyIncome[days[i]] ?? 0,
                        color: AppColors.income,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                      BarChartRodData(
                        toY: dailyExpense[days[i]] ?? 0,
                        color: AppColors.expense,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── DAILY BAR CHART (last 7 days) ──────────────────────────

class _DailyBarChart extends StatelessWidget {
  final Map<String, double> dailyIncome;
  final Map<String, double> dailyExpense;
  final DateTime selectedDate;
  final bool isDark;

  const _DailyBarChart({
    required this.dailyIncome,
    required this.dailyExpense,
    required this.selectedDate,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Last 7 days ending on selectedDate
    final days = List.generate(7, (i) {
      final d = selectedDate.subtract(Duration(days: 6 - i));
      return (
        key: '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        label: DateFormat.E().format(d),
        isToday: d.day == selectedDate.day &&
            d.month == selectedDate.month &&
            d.year == selectedDate.year,
      );
    });

    final maxY = [...dailyIncome.values, ...dailyExpense.values]
            .fold<double>(0, (a, b) => a > b ? a : b) *
        1.2;

    return _ChartContainer(
      title: 'Last 7 Days',
      isDark: isDark,
      child: Column(
        children: [
          Row(
            children: [
              _Legend(color: AppColors.income, label: 'Income'),
              const SizedBox(width: 16),
              _Legend(color: AppColors.expense, label: 'Expense'),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: maxY > 0 ? maxY : 100,
                barTouchData: BarTouchData(enabled: true),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= days.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            days[idx].label,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                              fontWeight: days[idx].isToday
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: days[idx].isToday
                                  ? AppColors.primary
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barGroups: List.generate(days.length, (i) {
                  return BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: dailyIncome[days[i].key] ?? 0,
                        color: AppColors.income,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                      BarChartRodData(
                        toY: dailyExpense[days[i].key] ?? 0,
                        color: AppColors.expense,
                        width: 14,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SHARED CHART CONTAINER ──────────────────────────────────

class _ChartContainer extends StatelessWidget {
  final String title;
  final bool isDark;
  final Widget child;

  const _ChartContainer({
    required this.title,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

// ─── STAT CARD ──────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;
  final bool isDark;

  const _StatCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(symbol: 'Ks ', decimalDigits: 0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 8),
              Text(label, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            formatter.format(amount),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── LEGEND ──────────────────────────────────────

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

// ─── CATEGORY BREAKDOWN ──────────────────────────────────────

class _CategoryBreakdown extends StatelessWidget {
  final List spending;
  final double totalExpense;
  final bool isDark;
  final StatisticsViewMode viewMode;

  const _CategoryBreakdown({
    required this.spending,
    required this.totalExpense,
    required this.isDark,
    required this.viewMode,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(symbol: 'Ks ', decimalDigits: 0);

    final periodLabel = switch (viewMode) {
      StatisticsViewMode.monthly => 'this month',
      StatisticsViewMode.weekly => 'this week',
      StatisticsViewMode.daily => 'this day',
    };

    if (spending.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Column(
          children: [
            Text('Spending by Category', style: theme.textTheme.titleMedium),
            const SizedBox(height: 24),
            Text('No expense data for $periodLabel',
                style: theme.textTheme.bodySmall),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spending by Category', style: theme.textTheme.titleMedium),
          const SizedBox(height: 20),

          // Donut chart
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 50,
                sections: spending.asMap().entries.map((entry) {
                  final s = entry.value;
                  final pct = totalExpense > 0
                      ? (s.totalAmount / totalExpense * 100)
                      : 0.0;
                  return PieChartSectionData(
                    value: s.totalAmount,
                    color: Color(s.category.color),
                    radius: 35,
                    title: '${pct.toStringAsFixed(0)}%',
                    titleStyle: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Legend
          ...spending.map((s) {
            final pct = totalExpense > 0
                ? (s.totalAmount / totalExpense * 100)
                : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Color(s.category.color).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(s.category.icon,
                          style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.category.name,
                        style: theme.textTheme.titleSmall),
                  ),
                  Text(
                    formatter.format(s.totalAmount),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${pct.toStringAsFixed(1)}%',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
