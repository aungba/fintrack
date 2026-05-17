import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../../accounts/bloc/account_bloc.dart';
import '../../categories/bloc/category_bloc.dart';
import '../../transactions/bloc/transaction_bloc.dart';
import '../../dashboard/bloc/dashboard_bloc.dart';

class TransactionFormScreen extends StatefulWidget {
  final int? transactionId;
  final String? transactionType;

  const TransactionFormScreen({
    super.key,
    this.transactionId,
    this.transactionType,
  });

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  late String _type;
  int? _selectedAccountId;
  int? _selectedToAccountId;
  int? _selectedCategoryId;
  DateTime _selectedDate = DateTime.now();
  bool _isRecurring = false;
  String? _recurrenceType;

  bool get isEditing => widget.transactionId != null;

  @override
  void initState() {
    super.initState();
    _type = widget.transactionType ?? 'expense';

    if (isEditing) {
      _loadTransaction();
    }
  }

  Future<void> _loadTransaction() async {
    final db = context.read<AppDatabase>();
    final txn = await db.transactionDao.getTransactionById(widget.transactionId!);
    setState(() {
      _type = txn.type;
      _amountController.text = txn.amount.toString();
      _descriptionController.text = txn.description ?? '';
      _selectedAccountId = txn.accountId;
      _selectedToAccountId = txn.toAccountId;
      _selectedCategoryId = txn.categoryId;
      _selectedDate = txn.date;
      _isRecurring = txn.isRecurring;
      _recurrenceType = txn.recurrenceType;
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Transaction' : 'Add Transaction'),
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
            // Type selector
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  _TypeTab(
                    label: 'Income',
                    isSelected: _type == 'income',
                    color: AppColors.income,
                    onTap: () => setState(() => _type = 'income'),
                  ),
                  _TypeTab(
                    label: 'Expense',
                    isSelected: _type == 'expense',
                    color: AppColors.expense,
                    onTap: () => setState(() => _type = 'expense'),
                  ),
                  _TypeTab(
                    label: 'Transfer',
                    isSelected: _type == 'transfer',
                    color: AppColors.transfer,
                    onTap: () => setState(() => _type = 'transfer'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Amount
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    (isDark ? AppColors.darkCard : AppColors.lightCard),
                    (isDark ? AppColors.darkSurface : AppColors.lightBackground),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: TextFormField(
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: '0.00',
                  hintStyle: theme.textTheme.headlineLarge?.copyWith(
                    color: theme.textTheme.bodySmall?.color,
                  ),
                  fillColor: Colors.transparent,
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Enter amount';
                  if (double.tryParse(value) == null) return 'Invalid amount';
                  if (double.parse(value) <= 0) return 'Amount must be positive';
                  return null;
                },
              ),
            ),

            const SizedBox(height: 20),

            // Category selector
            if (_type != 'transfer')
              BlocBuilder<CategoryBloc, CategoryState>(
                builder: (context, catState) {
                  final cats = _type == 'income'
                      ? catState.incomeCategories
                      : catState.expenseCategories;

                  return _SelectorField(
                    label: 'Category',
                    value: _selectedCategoryId != null
                        ? cats
                            .where((c) => c.id == _selectedCategoryId)
                            .firstOrNull
                            ?.name
                        : null,
                    leading: _selectedCategoryId != null
                        ? cats
                            .where((c) => c.id == _selectedCategoryId)
                            .firstOrNull
                            ?.icon
                        : null,
                    hint: 'Select category',
                    isDark: isDark,
                    onTap: () async {
                      final selected = await _showCategoryPicker(context, cats);
                      if (selected != null) {
                        setState(() => _selectedCategoryId = selected);
                      }
                    },
                  );
                },
              ),

            if (_type != 'transfer') const SizedBox(height: 12),

            // Account selector
            BlocBuilder<AccountBloc, AccountState>(
              builder: (context, accState) {
                return _SelectorField(
                  label: _type == 'transfer' ? 'From Account' : 'Account',
                  value: _selectedAccountId != null
                      ? accState.accounts
                          .where((a) => a.account.id == _selectedAccountId)
                          .firstOrNull
                          ?.account
                          .name
                      : null,
                  hint: 'Select account',
                  isDark: isDark,
                  onTap: () async {
                    final selected =
                        await _showAccountPicker(context, accState.accounts);
                    if (selected != null) {
                      setState(() => _selectedAccountId = selected);
                    }
                  },
                );
              },
            ),

            // To Account (for transfers)
            if (_type == 'transfer') ...[
              const SizedBox(height: 12),
              BlocBuilder<AccountBloc, AccountState>(
                builder: (context, accState) {
                  return _SelectorField(
                    label: 'To Account',
                    value: _selectedToAccountId != null
                        ? accState.accounts
                            .where(
                                (a) => a.account.id == _selectedToAccountId)
                            .firstOrNull
                            ?.account
                            .name
                        : null,
                    hint: 'Select destination account',
                    isDark: isDark,
                    onTap: () async {
                      final selected =
                          await _showAccountPicker(context, accState.accounts);
                      if (selected != null) {
                        setState(() => _selectedToAccountId = selected);
                      }
                    },
                  );
                },
              ),
            ],

            const SizedBox(height: 12),

            // Date picker
            _SelectorField(
              label: 'Date',
              value: DateFormat.yMMMd().add_jm().format(_selectedDate),
              hint: 'Select date',
              isDark: isDark,
              leadingIcon: Icons.calendar_today_rounded,
              onTap: () async {
                final date = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                );
                if (date != null) {
                  final time = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(_selectedDate),
                  );
                  setState(() {
                    _selectedDate = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      time?.hour ?? _selectedDate.hour,
                      time?.minute ?? _selectedDate.minute,
                    );
                  });
                }
              },
            ),

            const SizedBox(height: 12),

            // Description
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Add a note...',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
              maxLines: 2,
            ),

            const SizedBox(height: 16),

            // Recurring toggle
            Row(
              children: [
                Expanded(
                  child: SwitchListTile(
                    title: Text('Recurring', style: theme.textTheme.titleSmall),
                    value: _isRecurring,
                    onChanged: (v) => setState(() => _isRecurring = v),
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppColors.primary,
                  ),
                ),
              ],
            ),

            if (_isRecurring) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _recurrenceType,
                decoration: const InputDecoration(
                  labelText: 'Recurrence',
                  prefixIcon: Icon(Icons.repeat_rounded),
                ),
                items: const [
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                  DropdownMenuItem(value: 'biweekly', child: Text('Bi-weekly')),
                  DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                  DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                ],
                onChanged: (v) => setState(() => _recurrenceType = v),
              ),
            ],

            const SizedBox(height: 32),

            // Save button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _onSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  isEditing ? 'Update Transaction' : 'Save Transaction',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  void _onSave() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedAccountId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an account')),
      );
      return;
    }
    if (_type != 'transfer' && _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    final amount = double.parse(_amountController.text);

    // Get the currency from the selected account
    final accState = context.read<AccountBloc>().state;
    final selectedAcc = accState.accounts
        .firstWhere((a) => a.account.id == _selectedAccountId);
    final currencyId = selectedAcc.account.currencyId;
    final exchangeRate = selectedAcc.currency.exchangeRate;

    // Use a default category for transfers
    int categoryId = _selectedCategoryId ?? 1;

    if (isEditing) {
      // Update existing transaction
      final updatedTxn = Transaction(
        id: widget.transactionId!,
        type: _type,
        amount: amount,
        accountId: _selectedAccountId!,
        toAccountId: _type == 'transfer' ? _selectedToAccountId : null,
        categoryId: categoryId,
        currencyId: currencyId,
        exchangeRate: exchangeRate,
        description: _descriptionController.text.isEmpty
            ? null
            : _descriptionController.text,
        date: _selectedDate,
        isRecurring: _isRecurring,
        recurrenceType: _recurrenceType,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      context.read<TransactionBloc>().add(UpdateTransaction(updatedTxn));
    } else {
      // Insert new transaction
      final txnCompanion = TransactionsCompanion.insert(
        type: _type,
        amount: amount,
        accountId: _selectedAccountId!,
        toAccountId: Value(_type == 'transfer' ? _selectedToAccountId : null),
        categoryId: categoryId,
        currencyId: currencyId,
        exchangeRate: Value(exchangeRate),
        description: Value(_descriptionController.text.isEmpty
            ? null
            : _descriptionController.text),
        date: _selectedDate,
        isRecurring: Value(_isRecurring),
        recurrenceType: Value(_recurrenceType),
      );
      context.read<TransactionBloc>().add(AddTransaction(txnCompanion));
    }

    context.read<DashboardBloc>().add(RefreshDashboard());
    context.pop();
  }

  Future<int?> _showCategoryPicker(
      BuildContext context, List<Category> categories) async {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.5,
        maxChildSize: 0.8,
        minChildSize: 0.3,
        expand: false,
        builder: (_, controller) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Select Category',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: controller,
                itemCount: categories.length,
                itemBuilder: (_, i) {
                  final cat = categories[i];
                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Color(cat.color).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(cat.icon, style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                    title: Text(cat.name),
                    onTap: () => Navigator.pop(ctx, cat.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<int?> _showAccountPicker(
      BuildContext context, List accounts) async {
    return showModalBottomSheet<int>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Select Account',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ),
          ...accounts.map((acc) => ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Color(acc.account.color).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded),
                ),
                title: Text(acc.account.name),
                subtitle: Text('${acc.currency.symbol} ${NumberFormat('#,##0.00').format(acc.currentBalance)}'),
                onTap: () => Navigator.pop(ctx, acc.account.id),
              )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TypeTab({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? color : Theme.of(context).textTheme.bodyMedium?.color,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectorField extends StatelessWidget {
  final String label;
  final String? value;
  final String? leading;
  final IconData? leadingIcon;
  final String hint;
  final bool isDark;
  final VoidCallback onTap;

  const _SelectorField({
    required this.label,
    this.value,
    this.leading,
    this.leadingIcon,
    required this.hint,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: leading != null
              ? Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(leading!, style: const TextStyle(fontSize: 18)),
                )
              : leadingIcon != null
                  ? Icon(leadingIcon)
                  : null,
          suffixIcon: const Icon(Icons.chevron_right_rounded),
        ),
        child: Text(
          value ?? hint,
          style: TextStyle(
            color: value != null
                ? theme.textTheme.bodyLarge?.color
                : theme.textTheme.bodySmall?.color,
          ),
        ),
      ),
    );
  }
}
