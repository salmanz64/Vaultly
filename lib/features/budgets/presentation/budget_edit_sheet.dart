import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/budgets_dao.dart';
import '../../../core/di/providers.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../domain/budget_status.dart';
import '../domain/recurring_budget.dart';
import '../viewmodels/budgets_viewmodel.dart';

/// Shared editor for the overall budget and for per-category budgets.
class BudgetEditSheet extends ConsumerStatefulWidget {
  const BudgetEditSheet({
    super.key,
    required this.month,
    this.snapshot,
    this.categories = const [],
    this.isRecurring = false,
  });

  final DateTime month;
  final BudgetSnapshot? snapshot;
  final List<CategoryRow> categories;
  final bool isRecurring;

  bool get _isOverall => snapshot?.isOverall ?? categories.isEmpty;

  @override
  ConsumerState<BudgetEditSheet> createState() => _BudgetEditSheetState();
}

class _BudgetEditSheetState extends ConsumerState<BudgetEditSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amount;
  late bool _carryForward;
  late bool _repeatMonthly;
  late String? _categoryId;

  @override
  void initState() {
    super.initState();
    final snapshot = widget.snapshot;
    _amount = TextEditingController(
      text: snapshot == null
          ? ''
          : Money.toRupees(snapshot.baseBudgetMinor).toStringAsFixed(0),
    );
    _carryForward = snapshot?.budget.carryForward ?? false;
    _repeatMonthly = widget.isRecurring;
    _categoryId = snapshot?.budget.categoryId;
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = Money.parse(_amount.text) ?? 0;
    final repo = ref.read(budgetsRepositoryProvider);

    try {
      if (widget._isOverall) {
        if (amount <= 0) {
          await repo.removeOverall(widget.month);
        } else {
          await repo.setOverall(
            widget.month,
            amount,
            carryForward: _carryForward,
          );
        }
      } else {
        final categoryId = _categoryId;
        if (categoryId == null) return;
        await repo.setCategoryBudgetOrRemove(
          categoryId,
          widget.month,
          amount,
          carryForward: _carryForward,
        );
      }

      final scope = widget._isOverall
          ? BudgetsDao.overallScope
          : _categoryId;
      if (_repeatMonthly && amount > 0 && scope != null) {
        await repo.upsertRecurring(
          RecurringBudget(
            scopeKey: scope,
            categoryId: widget._isOverall ? null : _categoryId,
            amountMinor: amount,
            carryForward: _carryForward,
            startYear: widget.month.year,
            startMonth: widget.month.month,
          ),
        );
      } else if (scope != null) {
        await repo.removeRecurring(scope);
      }
      ref.invalidate(recurringBudgetsProvider);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save the budget.')),
        );
      }
    }
  }

  Future<void> _delete() async {
    final snapshot = widget.snapshot;
    if (snapshot == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${snapshot.name}?'),
        content: const Text('Your transactions will not be changed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final repo = ref.read(budgetsRepositoryProvider);
    final scope = widget._isOverall
        ? BudgetsDao.overallScope
        : snapshot.budget.categoryId;
    if (widget._isOverall) {
      await repo.removeOverall(widget.month);
    } else {
      await repo.remove(snapshot.budget.id);
    }
    if (scope != null) await repo.removeRecurring(scope);
    ref.invalidate(recurringBudgetsProvider);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.snapshot != null;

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
                isEdit
                    ? 'Edit ${widget._isOverall ? 'monthly' : 'category'} budget'
                    : 'Add category budget',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              if (!widget._isOverall)
                DropdownButtonFormField<String?>(
                  initialValue: _categoryId,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Choose a category'),
                    ),
                    for (final category in widget.categories)
                      DropdownMenuItem<String?>(
                        value: category.id,
                        child: Text(category.name),
                      ),
                  ],
                  validator: (value) =>
                      value == null ? 'Choose a category' : null,
                  onChanged: (value) =>
                      setState(() => _categoryId = value),
                ),
              if (!widget._isOverall) const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _amount,
                autofocus: widget._isOverall,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly limit',
                  prefixText: '₹ ',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter an amount (or 0 to remove)';
                  }
                  return Money.parse(value) == null
                      ? 'Enter a valid amount'
                      : null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Carry forward unused budget'),
                subtitle: const Text(
                  'Adds leftovers from the previous month',
                ),
                value: _carryForward,
                onChanged: (value) =>
                    setState(() => _carryForward = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Use every month'),
                subtitle: const Text(
                  'Apply this budget automatically to future months',
                ),
                value: _repeatMonthly,
                onChanged: (value) =>
                    setState(() => _repeatMonthly = value),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  if (isEdit)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _delete,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE5484D),
                        ),
                        child: const Text('Remove'),
                      ),
                    ),
                  if (isEdit) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
