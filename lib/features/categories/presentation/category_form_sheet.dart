import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../home/viewmodels/home_viewmodel.dart';

const _iconChoices = [
  'restaurant',
  'shopping_basket',
  'directions_car',
  'shopping_bag',
  'home',
  'bolt',
  'movie',
  'favorite',
  'school',
  'subscriptions',
  'flight',
  'spa',
  'trending_up',
  'category',
  'payments',
  'account_balance_wallet',
  'calendar',
  'pie',
  'wallet',
  'savings',
  'shield',
  'verified',
  'sparkle',
  'info',
];

const _colorChoices = [
  0xFFFF8A65,
  0xFF66BB6A,
  0xFF42A5F5,
  0xFFAB47BC,
  0xFF5C6BC0,
  0xFFFFCA28,
  0xFFEC407A,
  0xFFEF5350,
  0xFF26A69A,
  0xFF7E57C2,
  0xFF29B6F6,
  0xFF26C6DA,
  0xFF9CCC65,
  0xFF90A4AE,
  0xFF0B6E63,
  0xFF2E7D32,
];

class CategoryFormSheet extends ConsumerStatefulWidget {
  const CategoryFormSheet({super.key, this.existing});

  final CategoryRow? existing;

  @override
  ConsumerState<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _budget = TextEditingController();

  late TransactionType _type;
  late String _iconName;
  late int _colorValue;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _name.text = existing.name;
      _type = existing.type;
      _iconName = existing.iconName;
      _colorValue = existing.colorValue;
      ref
          .read(budgetsRepositoryProvider)
          .categoryBudget(existing.id, ref.read(selectedMonthProvider))
          .then((budget) {
        if (budget != null && mounted) {
          _budget.text = Money.toRupees(budget.amountMinor).toStringAsFixed(0);
        }
      });
    } else {
      _type = TransactionType.expense;
      _iconName = 'category';
      _colorValue = _colorChoices.first;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final month = ref.read(selectedMonthProvider);
    final existing = widget.existing;
    final budgetMinor = _budget.text.trim().isEmpty
        ? 0
        : Money.parse(_budget.text) ?? 0;

    try {
      final repo = ref.read(categoriesRepositoryProvider);
      final String categoryId;
      if (existing != null) {
        categoryId = existing.id;
        await repo.update(
          existing.copyWith(
            name: _name.text.trim(),
            iconName: _iconName,
            colorValue: _colorValue,
            type: _type,
            updatedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      } else {
        categoryId = const Uuid().v4();
        await repo.create(
          name: _name.text.trim(),
          iconName: _iconName,
          colorValue: _colorValue,
          type: _type,
        );
      }

      await ref.read(budgetsRepositoryProvider).setCategoryBudgetOrRemove(
            categoryId,
            month,
            budgetMinor,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save the category.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                _isEdit ? 'Edit category' : 'New category',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _name,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Category name'),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a category name'
                    : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Expense'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Income'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (values) =>
                    setState(() => _type = values.first),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Icon', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final name in _iconChoices)
                    _ChoiceIcon(
                      iconName: name,
                      selected: name == _iconName,
                      onTap: () => setState(() => _iconName = name),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Colour', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final color in _colorChoices)
                    GestureDetector(
                      onTap: () => setState(() => _colorValue = color),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(color),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _colorValue == color
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: _colorValue == color
                            ? const Icon(
                                Icons.check_rounded,
                                color: Colors.white,
                                size: 18,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _budget,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly budget (optional)',
                  prefixText: '₹ ',
                  hintText: 'Leave empty for no budget',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  return Money.parse(value) == null
                      ? 'Enter a valid amount'
                      : null;
                },
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: _save,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(_isEdit ? 'Save changes' : 'Create category'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChoiceIcon extends StatelessWidget {
  const _ChoiceIcon({
    required this.iconName,
    required this.selected,
    required this.onTap,
  });

  final String iconName;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: selected
              ? Border.all(color: theme.colorScheme.primary)
              : null,
        ),
        child: Icon(
          AppIcons.fromName(iconName),
          color: selected
              ? theme.colorScheme.onPrimaryContainer
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
