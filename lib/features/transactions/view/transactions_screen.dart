import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/transaction_bloc.dart';
import '../../../data/daos/transaction_dao.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search transactions...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () {
                      // TODO: Open filter sheet
                    },
                  ),
                ),
                onChanged: (value) {
                  context
                      .read<TransactionBloc>()
                      .add(SearchTransactions(value));
                },
              ),
            ),

            // Filter chips
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: BlocBuilder<TransactionBloc, TransactionState>(
                buildWhen: (prev, curr) =>
                    prev.activeFilter != curr.activeFilter,
                builder: (context, state) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'All',
                          isSelected: state.activeFilter == null,
                          onTap: () => context
                              .read<TransactionBloc>()
                              .add(FilterTransactions()),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Income',
                          isSelected: state.activeFilter == 'income',
                          color: AppColors.income,
                          onTap: () => context
                              .read<TransactionBloc>()
                              .add(FilterTransactions(type: 'income')),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Expense',
                          isSelected: state.activeFilter == 'expense',
                          color: AppColors.expense,
                          onTap: () => context
                              .read<TransactionBloc>()
                              .add(FilterTransactions(type: 'expense')),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Transfer',
                          isSelected: state.activeFilter == 'transfer',
                          color: AppColors.transfer,
                          onTap: () => context
                              .read<TransactionBloc>()
                              .add(FilterTransactions(type: 'transfer')),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Transaction list
            Expanded(
              child: BlocBuilder<TransactionBloc, TransactionState>(
                builder: (context, state) {
                  if (state.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (state.transactions.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 64,
                            color: theme.textTheme.bodySmall?.color,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No transactions found',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tap + to add a transaction',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    );
                  }

                  final grouped = state.groupedTransactions;
                  final dateKeys = grouped.keys.toList()
                    ..sort((a, b) => b.compareTo(a));

                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: dateKeys.length,
                    itemBuilder: (context, index) {
                      final date = dateKeys[index];
                      final txns = grouped[date]!;

                      // Calculate subtotal
                      double subtotal = 0;
                      for (final t in txns) {
                        if (t.transaction.type == 'income') {
                          subtotal += t.transaction.amount;
                        } else if (t.transaction.type == 'expense') {
                          subtotal -= t.transaction.amount;
                        }
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Date header with subtotal
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatDateHeader(date),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${subtotal >= 0 ? '+' : ''}${NumberFormat.currency(symbol: 'Ks ', decimalDigits: 0).format(subtotal)}',
                                  style:
                                      theme.textTheme.titleSmall?.copyWith(
                                    color: subtotal >= 0
                                        ? AppColors.income
                                        : AppColors.expense,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Transactions
                          ...txns.map((txn) => _TransactionRow(
                                txn: txn,
                                isDark: isDark,
                                onTap: () => context.push(
                                    '/transaction/edit/${txn.transaction.id}'),
                                onDelete: () {
                                  context.read<TransactionBloc>().add(
                                      DeleteTransaction(txn.transaction.id));
                                },
                              )),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (date == today) return 'Today — ${DateFormat.MMMd().format(date)}';
    if (date == yesterday) {
      return 'Yesterday — ${DateFormat.MMMd().format(date)}';
    }
    return DateFormat.yMMMd().format(date);
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor = color ?? AppColors.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withOpacity(0.15)
              : isDark
                  ? AppColors.darkSurface
                  : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? activeColor
                : isDark
                    ? AppColors.darkBorder
                    : AppColors.lightBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected
                ? activeColor
                : theme.textTheme.bodyMedium?.color,
          ),
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final TransactionWithDetails txn;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _TransactionRow({
    required this.txn,
    required this.isDark,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isExpense = txn.transaction.type == 'expense';
    final isTransfer = txn.transaction.type == 'transfer';
    final color = isExpense
        ? AppColors.expense
        : isTransfer
            ? AppColors.transfer
            : AppColors.income;
    final sign = isExpense ? '-' : isTransfer ? '' : '+';
    final formatter = NumberFormat.currency(
      symbol: txn.currency.symbol,
      decimalDigits: 2,
    );

    return Dismissible(
      key: ValueKey(txn.transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.expense.withOpacity(0.2),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.expense),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Transaction'),
            content: const Text('Are you sure you want to delete this transaction?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Delete', style: TextStyle(color: AppColors.expense)),
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => onDelete(),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Color(txn.category.color).withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(txn.category.icon, style: const TextStyle(fontSize: 20)),
          ),
        ),
        title: Text(
          txn.category.name,
          style: theme.textTheme.titleSmall,
        ),
        subtitle: Text(
          txn.transaction.description ??
              txn.account.name,
          style: theme.textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$sign${formatter.format(txn.transaction.amount)}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              DateFormat.jm().format(txn.transaction.date),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
