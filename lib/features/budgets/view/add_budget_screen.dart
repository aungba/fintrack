import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../categories/bloc/category_bloc.dart';
import '../bloc/budget_bloc.dart';
import '../../../data/database/app_database.dart';

class AddBudgetScreen extends StatefulWidget {
  const AddBudgetScreen({super.key});

  @override
  State<AddBudgetScreen> createState() => _AddBudgetScreenState();
}

class _AddBudgetScreenState extends State<AddBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  String _period = 'monthly';
  Category? _selectedCategory;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Budget'),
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
            // Category Selector
            Text('CATEGORY',
                style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600, letterSpacing: 1)),
            const SizedBox(height: 8),
            BlocBuilder<CategoryBloc, CategoryState>(
              builder: (context, state) {
                final expenseCategories = state.expenseCategories;
                return Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color:
                          isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: expenseCategories.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No expense categories found'),
                        )
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: expenseCategories.map((cat) {
                            final isSelected =
                                _selectedCategory?.id == cat.id;
                            final catColor = Color(cat.color);
                            return Padding(
                              padding: const EdgeInsets.all(4),
                              child: ChoiceChip(
                                selected: isSelected,
                                label: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(cat.icon,
                                        style:
                                            const TextStyle(fontSize: 16)),
                                    const SizedBox(width: 6),
                                    Text(cat.name),
                                  ],
                                ),
                                selectedColor: catColor.withOpacity(0.2),
                                backgroundColor: isDark
                                    ? AppColors.darkSurface
                                    : AppColors.lightBackground,
                                side: BorderSide(
                                  color: isSelected
                                      ? catColor
                                      : Colors.transparent,
                                ),
                                onSelected: (selected) {
                                  setState(() {
                                    _selectedCategory =
                                        selected ? cat : null;
                                  });
                                },
                              ),
                            );
                          }).toList(),
                        ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Amount
            Text('BUDGET AMOUNT',
                style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600, letterSpacing: 1)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                hintText: '0.00',
                prefixText: 'Ks ',
                filled: true,
                fillColor: isDark ? AppColors.darkCard : AppColors.lightCard,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Required';
                final amount = double.tryParse(value);
                if (amount == null || amount <= 0) return 'Enter a valid amount';
                return null;
              },
            ),

            const SizedBox(height: 24),

            // Period Selector
            Text('PERIOD',
                style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600, letterSpacing: 1)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  _PeriodOption(
                    label: 'Weekly',
                    value: 'weekly',
                    groupValue: _period,
                    onChanged: (v) => setState(() => _period = v),
                    isDark: isDark,
                  ),
                  _PeriodOption(
                    label: 'Monthly',
                    value: 'monthly',
                    groupValue: _period,
                    onChanged: (v) => setState(() => _period = v),
                    isDark: isDark,
                  ),
                  _PeriodOption(
                    label: 'Yearly',
                    value: 'yearly',
                    groupValue: _period,
                    onChanged: (v) => setState(() => _period = v),
                    isDark: isDark,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // Save Button
            FilledButton(
              onPressed: _saveBudget,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text('Create Budget',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  void _saveBudget() {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a category')),
      );
      return;
    }

    final now = DateTime.now();
    DateTime startDate;
    switch (_period) {
      case 'weekly':
        startDate = now.subtract(Duration(days: now.weekday - 1));
        break;
      case 'yearly':
        startDate = DateTime(now.year, 1, 1);
        break;
      default: // monthly
        startDate = DateTime(now.year, now.month, 1);
    }

    context.read<BudgetBloc>().add(AddBudget(
          categoryId: _selectedCategory!.id,
          amount: double.parse(_amountController.text),
          period: _period,
          startDate: startDate,
        ));

    context.pop();
  }
}

class _PeriodOption extends StatelessWidget {
  final String label;
  final String value;
  final String groupValue;
  final ValueChanged<String> onChanged;
  final bool isDark;

  const _PeriodOption({
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = value == groupValue;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.primary : null,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
