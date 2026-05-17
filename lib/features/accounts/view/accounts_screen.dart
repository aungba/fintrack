import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../bloc/account_bloc.dart';
import '../../../data/daos/account_dao.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Accounts'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push('/account/add'),
          ),
        ],
      ),
      body: BlocBuilder<AccountBloc, AccountState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final formatter = NumberFormat.currency(symbol: 'Ks ', decimalDigits: 0);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Net Worth Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryDark, AppColors.accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'Total Net Worth',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatter.format(state.totalNetWorth),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -1,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Account cards
              ...state.accounts.map((acc) => _AccountCard(
                    account: acc,
                    isDark: isDark,
                    onTap: () =>
                        context.push('/account/edit/${acc.account.id}'),
                    onDelete: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Account'),
                          content: Text(
                              'Are you sure you want to archive "${acc.account.name}"?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              onPressed: () {
                                context
                                    .read<AccountBloc>()
                                    .add(ArchiveAccount(acc.account.id));
                                Navigator.pop(ctx);
                              },
                              child: const Text('Archive',
                                  style:
                                      TextStyle(color: AppColors.expense)),
                            ),
                          ],
                        ),
                      );
                    },
                  )),

              if (state.accounts.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    children: [
                      Icon(Icons.account_balance_wallet_outlined,
                          size: 64,
                          color: theme.textTheme.bodySmall?.color),
                      const SizedBox(height: 16),
                      Text('No accounts yet',
                          style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text('Add your first account to start tracking',
                          style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/account/add'),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  final AccountWithCurrency account;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _AccountCard({
    required this.account,
    required this.isDark,
    required this.onTap,
    required this.onDelete,
  });

  Color get _typeColor {
    switch (account.account.type) {
      case 'cash':
        return AppColors.accountCash;
      case 'bank':
        return AppColors.accountBank;
      case 'savings':
        return AppColors.accountSavings;
      case 'credit_card':
        return AppColors.accountCreditCard;
      case 'e_wallet':
        return AppColors.accountEWallet;
      default:
        return AppColors.primary;
    }
  }

  String get _typeLabel {
    switch (account.account.type) {
      case 'cash':
        return 'Cash';
      case 'bank':
        return 'Bank';
      case 'savings':
        return 'Savings';
      case 'credit_card':
        return 'Credit Card';
      case 'e_wallet':
        return 'E-Wallet';
      default:
        return 'Other';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatter = NumberFormat.currency(
      symbol: account.currency.symbol,
      decimalDigits: 2,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        onLongPress: onDelete,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border(
              left: BorderSide(color: _typeColor, width: 4),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _typeColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getAccountIcon(),
                  color: _typeColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.account.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _typeLabel,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                formatter.format(account.currentBalance),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.textTheme.bodySmall?.color,
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getAccountIcon() {
    switch (account.account.type) {
      case 'cash':
        return Icons.wallet_rounded;
      case 'bank':
        return Icons.account_balance_rounded;
      case 'savings':
        return Icons.savings_rounded;
      case 'credit_card':
        return Icons.credit_card_rounded;
      case 'e_wallet':
        return Icons.phone_android_rounded;
      default:
        return Icons.account_balance_wallet_rounded;
    }
  }
}
