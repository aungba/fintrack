import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:drift/drift.dart' show Value;
import '../../../core/theme/app_colors.dart';
import '../../../data/database/app_database.dart';
import '../bloc/category_bloc.dart';

class CategoryFormScreen extends StatefulWidget {
  final int? categoryId;
  final String? categoryType;

  const CategoryFormScreen({super.key, this.categoryId, this.categoryType});

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _budgetController = TextEditingController();

  String _type = 'expense';
  String _selectedIcon = '📦';
  int _selectedColor = 0xFF6C63FF;
  bool _hasBudget = false;

  bool get isEditing => widget.categoryId != null;

  final _icons = [
    '🍕', '🚗', '🏠', '💡', '🛒', '🎬', '💊', '📚',
    '✈️', '🎁', '📱', '🔧', '💼', '💻', '📈', '💰',
    '🔄', '🎮', '🏋️', '🐕', '👶', '🎵', '☕', '🍺',
  ];

  final _colors = [
    0xFFFF9800, 0xFF2196F3, 0xFF9C27B0, 0xFFFFEB3B,
    0xFFE91E63, 0xFF00BCD4, 0xFF4CAF50, 0xFF3F51B5,
    0xFF009688, 0xFFFF5722, 0xFF607D8B, 0xFF795548,
  ];

  @override
  void initState() {
    super.initState();
    _type = widget.categoryType ?? 'expense';
    if (isEditing) _loadCategory();
  }

  Future<void> _loadCategory() async {
    final db = context.read<AppDatabase>();
    final cat = await db.categoryDao.getCategoryById(widget.categoryId!);
    setState(() {
      _nameController.text = cat.name;
      _type = cat.type;
      _selectedIcon = cat.icon;
      _selectedColor = cat.color;
      if (cat.budgetLimit != null) {
        _hasBudget = true;
        _budgetController.text = cat.budgetLimit.toString();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Category' : 'Add Category'),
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
            // Name
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Category Name',
                hintText: 'e.g. Food & Dining',
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(12),
                  child:
                      Text(_selectedIcon, style: const TextStyle(fontSize: 18)),
                ),
              ),
              validator: (v) => v == null || v.isEmpty ? 'Enter a name' : null,
            ),

            const SizedBox(height: 24),

            // Icon picker
            Text('Icon', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _icons.map((icon) {
                final isSelected = _selectedIcon == icon;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIcon = icon),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withOpacity(0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.primary
                            : theme.dividerColor,
                      ),
                    ),
                    child: Center(
                      child: Text(icon, style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Color picker
            Text('Color', style: theme.textTheme.titleSmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _colors.map((color) {
                final isSelected = _selectedColor == color;
                return GestureDetector(
                  onTap: () => setState(() => _selectedColor = color),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(color),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            isSelected ? Colors.white : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: Color(color).withOpacity(0.4),
                                blurRadius: 8,
                              )
                            ]
                          : null,
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 18)
                        : null,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Budget (expense only)
            if (_type == 'expense') ...[
              SwitchListTile(
                title: Text('Monthly Budget', style: theme.textTheme.titleSmall),
                subtitle: Text('Set a spending limit for this category',
                    style: theme.textTheme.bodySmall),
                value: _hasBudget,
                onChanged: (v) => setState(() => _hasBudget = v),
                contentPadding: EdgeInsets.zero,
                activeColor: AppColors.primary,
              ),
              if (_hasBudget)
                TextFormField(
                  controller: _budgetController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Budget Amount',
                    hintText: '0.00',
                    prefixIcon: Icon(Icons.attach_money_rounded),
                  ),
                ),
            ],

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _onSave,
                child:
                    Text(isEditing ? 'Update Category' : 'Create Category'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSave() {
    if (!_formKey.currentState!.validate()) return;

    final budgetLimit = _hasBudget && _budgetController.text.isNotEmpty
        ? double.tryParse(_budgetController.text)
        : null;

    if (isEditing) {
      // Update existing category
      final updatedCategory = Category(
        id: widget.categoryId!,
        name: _nameController.text.trim(),
        type: _type,
        icon: _selectedIcon,
        color: _selectedColor,
        budgetLimit: budgetLimit,
        parentId: null,
        sortOrder: 0,
        isArchived: false,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      context.read<CategoryBloc>().add(UpdateCategory(updatedCategory));
    } else {
      // Insert new category
      final companion = CategoriesCompanion.insert(
        name: _nameController.text.trim(),
        type: _type,
        icon: Value(_selectedIcon),
        color: Value(_selectedColor),
        budgetLimit: Value(budgetLimit),
      );
      context.read<CategoryBloc>().add(AddCategory(companion));
    }
    context.pop();
  }
}
