import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;
import '../../../core/theme/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../../accounts/bloc/account_bloc.dart';

class AccountFormScreen extends StatefulWidget {
  final int? accountId;

  const AccountFormScreen({super.key, this.accountId});

  @override
  State<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends State<AccountFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController(text: '0');
  final _notesController = TextEditingController();

  String _selectedType = 'cash';
  int? _selectedCurrencyId;
  int _selectedColor = 0xFF4CAF50;

  List<Currency> _currencies = [];
  bool get isEditing => widget.accountId != null;

  final _accountTypes = [
    ('cash', 'Cash', Icons.wallet_rounded, AppColors.accountCash),
    ('bank', 'Bank', Icons.account_balance_rounded, AppColors.accountBank),
    ('savings', 'Savings', Icons.savings_rounded, AppColors.accountSavings),
    ('credit_card', 'Credit Card', Icons.credit_card_rounded, AppColors.accountCreditCard),
    ('e_wallet', 'E-Wallet', Icons.phone_android_rounded, AppColors.accountEWallet),
  ];

  @override
  void initState() {
    super.initState();
    _loadCurrencies();
    if (isEditing) _loadAccount();
  }

  Future<void> _loadCurrencies() async {
    final db = context.read<AppDatabase>();
    final currencies = await db.currencyDao.getAllCurrencies();
    setState(() {
      _currencies = currencies;
      if (_selectedCurrencyId == null && currencies.isNotEmpty) {
        _selectedCurrencyId = currencies.firstWhere((c) => c.isBase, orElse: () => currencies.first).id;
      }
    });
  }

  Future<void> _loadAccount() async {
    final db = context.read<AppDatabase>();
    final account = await db.accountDao.getAccountById(widget.accountId!);
    setState(() {
      _nameController.text = account.name;
      _balanceController.text = account.initialBalance.toString();
      _notesController.text = account.notes ?? '';
      _selectedType = account.type;
      _selectedCurrencyId = account.currencyId;
      _selectedColor = account.color;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Account' : 'Add Account'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Account name
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Account Name',
                hintText: 'e.g. Cash Wallet',
                prefixIcon: Icon(Icons.label_outline_rounded),
              ),
              validator: (v) => v == null || v.isEmpty ? 'Enter a name' : null,
            ),

            const SizedBox(height: 20),

            // Account type
            Text('Account Type', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _accountTypes.map((type) {
                final isSelected = _selectedType == type.$1;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedType = type.$1;
                    _selectedColor = type.$4.value;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? type.$4.withOpacity(0.15)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            isSelected ? type.$4 : theme.dividerColor,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(type.$3,
                            size: 18,
                            color:
                                isSelected ? type.$4 : theme.iconTheme.color),
                        const SizedBox(width: 6),
                        Text(
                          type.$2,
                          style: TextStyle(
                            color: isSelected
                                ? type.$4
                                : theme.textTheme.bodyMedium?.color,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // Currency
            DropdownButtonFormField<int>(
              value: _selectedCurrencyId,
              decoration: const InputDecoration(
                labelText: 'Currency',
                prefixIcon: Icon(Icons.currency_exchange_rounded),
              ),
              items: _currencies
                  .map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text('${c.code} (${c.symbol}) — ${c.name}'),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCurrencyId = v),
              validator: (v) => v == null ? 'Select a currency' : null,
            ),

            const SizedBox(height: 16),

            // Initial balance
            TextFormField(
              controller: _balanceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Initial Balance',
                hintText: '0.00',
                prefixIcon: Icon(Icons.attach_money_rounded),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Enter balance';
                if (double.tryParse(v) == null) return 'Invalid number';
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Notes
            TextFormField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Add a note...',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 32),

            // Save button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _onSave,
                child: Text(isEditing ? 'Update Account' : 'Create Account'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSave() {
    if (!_formKey.currentState!.validate()) return;

    if (isEditing) {
      // Update existing account
      final updatedAccount = Account(
        id: widget.accountId!,
        name: _nameController.text.trim(),
        type: _selectedType,
        currencyId: _selectedCurrencyId!,
        initialBalance: double.parse(_balanceController.text),
        color: _selectedColor,
        icon: _selectedType,
        notes: _notesController.text.isEmpty ? null : _notesController.text,
        isArchived: false,
        sortOrder: 0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      context.read<AccountBloc>().add(UpdateAccount(updatedAccount));
    } else {
      // Insert new account
      final companion = AccountsCompanion.insert(
        name: _nameController.text.trim(),
        type: _selectedType,
        currencyId: _selectedCurrencyId!,
        initialBalance: Value(double.parse(_balanceController.text)),
        color: Value(_selectedColor),
        notes: Value(_notesController.text.isEmpty ? null : _notesController.text),
      );
      context.read<AccountBloc>().add(AddAccount(companion));
    }
    context.pop();
  }
}
