import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;
import '../../../core/theme/app_colors.dart';
import '../../../data/database/app_database.dart';

class CurrencyManagementScreen extends StatefulWidget {
  const CurrencyManagementScreen({super.key});

  @override
  State<CurrencyManagementScreen> createState() =>
      _CurrencyManagementScreenState();
}

class _CurrencyManagementScreenState extends State<CurrencyManagementScreen> {
  List<Currency> _currencies = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCurrencies();
  }

  Future<void> _loadCurrencies() async {
    final db = context.read<AppDatabase>();
    final currencies = await db.currencyDao.getAllCurrencies();
    setState(() {
      _currencies = currencies;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Currencies'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddCurrencyDialog(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Base currency info card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primaryDark, AppColors.accent],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.currency_exchange_rounded,
                          color: Colors.white, size: 36),
                      const SizedBox(height: 12),
                      Text(
                        'Base Currency',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Builder(builder: (_) {
                        final base = _currencies
                            .where((c) => c.isBase)
                            .firstOrNull;
                        return Text(
                          base != null
                              ? '${base.symbol} ${base.code} — ${base.name}'
                              : 'Not set',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Text(
                        'All balances are converted to this currency',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Section header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ALL CURRENCIES',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '${_currencies.length} currencies',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Currency list
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  child: Column(
                    children: _currencies.asMap().entries.map((entry) {
                      final index = entry.key;
                      final currency = entry.value;
                      final isLast = index == _currencies.length - 1;

                      return Column(
                        children: [
                          _CurrencyTile(
                            currency: currency,
                            isDark: isDark,
                            onTap: () =>
                                _showEditCurrencyDialog(currency),
                            onSetBase: () =>
                                _setBaseCurrency(currency),
                            onDelete: currency.isBase
                                ? null
                                : () => _deleteCurrency(currency),
                          ),
                          if (!isLast)
                            Divider(
                              height: 1,
                              indent: 56,
                              color: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder,
                            ),
                        ],
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 24),

                // Exchange rate info
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkSurface
                        : AppColors.lightBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : AppColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded,
                          size: 20,
                          color: theme.textTheme.bodySmall?.color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Exchange rates are relative to the base currency. '
                          'Tap a currency to edit its rate, or long-press to set it as the base.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 100),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCurrencyDialog,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  Future<void> _setBaseCurrency(Currency currency) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Base Currency'),
        content: Text(
            'Set ${currency.code} (${currency.name}) as your base currency?\n\n'
            'All balances will be displayed in this currency.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Set as Base'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final db = context.read<AppDatabase>();
      await db.currencyDao.setBaseCurrency(currency.id);
      await _loadCurrencies();
    }
  }

  Future<void> _deleteCurrency(Currency currency) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Currency'),
        content: Text(
            'Are you sure you want to delete ${currency.code}?\n\n'
            'This will fail if any accounts use this currency.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final db = context.read<AppDatabase>();
        await db.currencyDao.deleteCurrency(currency.id);
        await _loadCurrencies();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Cannot delete — currency is being used by an account'),
            ),
          );
        }
      }
    }
  }

  void _showAddCurrencyDialog() {
    _showCurrencyFormDialog(null);
  }

  void _showEditCurrencyDialog(Currency currency) {
    _showCurrencyFormDialog(currency);
  }

  void _showCurrencyFormDialog(Currency? existing) {
    final codeController =
        TextEditingController(text: existing?.code ?? '');
    final nameController =
        TextEditingController(text: existing?.name ?? '');
    final symbolController =
        TextEditingController(text: existing?.symbol ?? '');
    final rateController = TextEditingController(
        text: existing?.exchangeRate.toString() ?? '1.0');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing != null ? 'Edit Currency' : 'Add Currency'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: codeController,
                  decoration: const InputDecoration(
                    labelText: 'Currency Code',
                    hintText: 'e.g. USD',
                  ),
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 5,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Currency Name',
                    hintText: 'e.g. US Dollar',
                  ),
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: symbolController,
                  decoration: const InputDecoration(
                    labelText: 'Symbol',
                    hintText: 'e.g. \$',
                  ),
                  maxLength: 5,
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: rateController,
                  decoration: const InputDecoration(
                    labelText: 'Exchange Rate',
                    hintText: 'Rate relative to base currency',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    if (double.tryParse(v) == null) {
                      return 'Invalid number';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;

              final db = context.read<AppDatabase>();

              if (existing != null) {
                // Update
                await db.currencyDao.updateCurrency(
                  existing.copyWith(
                    code: codeController.text.trim().toUpperCase(),
                    name: nameController.text.trim(),
                    symbol: symbolController.text.trim(),
                    exchangeRate:
                        double.parse(rateController.text.trim()),
                    updatedAt: DateTime.now(),
                  ),
                );
              } else {
                // Insert
                await db.currencyDao.insertCurrency(
                  CurrenciesCompanion.insert(
                    code: codeController.text.trim().toUpperCase(),
                    name: nameController.text.trim(),
                    symbol: symbolController.text.trim(),
                    exchangeRate: Value(
                        double.parse(rateController.text.trim())),
                  ),
                );
              }

              if (ctx.mounted) Navigator.pop(ctx);
              await _loadCurrencies();
            },
            child: Text(existing != null ? 'Update' : 'Add'),
          ),
        ],
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  final Currency currency;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onSetBase;
  final VoidCallback? onDelete;

  const _CurrencyTile({
    required this.currency,
    required this.isDark,
    required this.onTap,
    required this.onSetBase,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onTap,
      onLongPress: onSetBase,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: currency.isBase
              ? AppColors.primary.withValues(alpha: 0.15)
              : (isDark ? AppColors.darkSurface : AppColors.lightBackground),
          borderRadius: BorderRadius.circular(12),
          border: currency.isBase
              ? Border.all(color: AppColors.primary, width: 2)
              : null,
        ),
        child: Center(
          child: Text(
            currency.symbol,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: currency.isBase
                  ? AppColors.primary
                  : theme.textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ),
      title: Row(
        children: [
          Text(
            currency.code,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (currency.isBase) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'BASE',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: Text(
        currency.name,
        style: theme.textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                currency.isBase ? '1.00' : currency.exchangeRate.toStringAsFixed(2),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (!currency.isBase)
                Text(
                  'per 1 base',
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
                ),
            ],
          ),
          if (onDelete != null) ...[
            const SizedBox(width: 4),
            IconButton(
              icon: Icon(Icons.delete_outline_rounded,
                  size: 18,
                  color: theme.textTheme.bodySmall?.color),
              onPressed: onDelete,
            ),
          ],
        ],
      ),
    );
  }
}
