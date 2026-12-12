import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/category_avatar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import 'category_form_sheet.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  TransactionType? _typeFilter;

  void _openForm({CategoryRow? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CategoryFormSheet(existing: existing),
    );
  }

  Future<void> _delete(
    CategoryRow category,
    List<CategoryRow> allCategories,
  ) async {
    final repo = ref.read(categoriesRepositoryProvider);
    final count = await repo.transactionCount(category.id);
    if (!mounted) return;

    if (count == 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Delete ${category.name}?'),
          content: const Text('This category has no transactions.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed == true) await repo.deleteSafely(category.id, null);
      return;
    }

    String? target;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final options = [
          const DropdownMenuItem<String?>(
            value: null,
            child: Text('Leave as Uncategorised'),
          ),
          for (final candidate in allCategories)
            if (candidate.id != category.id)
              DropdownMenuItem<String?>(
                value: candidate.id,
                child: Text(candidate.name),
              ),
        ];
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text('Delete ${category.name}?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '$count transaction${count == 1 ? '' : 's'} use this '
                  'category. Choose where to move them before deleting.',
                ),
                const SizedBox(height: AppSpacing.lg),
                DropdownButtonFormField<String?>(
                  initialValue: target,
                  decoration: const InputDecoration(
                    labelText: 'Reassign transactions to',
                  ),
                  items: options,
                  onChanged: (value) =>
                      setDialogState(() => target = value),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Move & delete'),
              ),
            ],
          ),
        );
      },
    );
    if (confirmed == true) await repo.deleteSafely(category.id, target);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);
    final budgetsAsync = ref.watch(
      budgetsForMonthProvider(ref.watch(selectedMonthProvider)),
    );
    final allCategories = categoriesAsync.value ?? const <CategoryRow>[];
    final budgets = budgetsAsync.value ?? const <BudgetRow>[];
    final budgetByCategory = {
      for (final budget in budgets)
        if (budget.categoryId != null) budget.categoryId!: budget.amountMinor,
    };

    final visible = allCategories.where((category) {
      if (_typeFilter != null && category.type != _typeFilter) return false;
      return true;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Categories',
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Organise your money your way. Deleting a category '
                      'lets you reassign its transactions safely.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        _FilterChip(
                          label: 'All',
                          selected: _typeFilter == null,
                          onSelected: (_) =>
                              setState(() => _typeFilter = null),
                        ),
                        _FilterChip(
                          label: 'Expense',
                          selected: _typeFilter == TransactionType.expense,
                          onSelected: (_) => setState(
                            () => _typeFilter = TransactionType.expense,
                          ),
                        ),
                        _FilterChip(
                          label: 'Income',
                          selected: _typeFilter == TransactionType.income,
                          onSelected: (_) => setState(
                            () => _typeFilter = TransactionType.income,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (categoriesAsync.isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: const EmptyState(
                  iconName: 'category',
                  title: 'No categories',
                  message: 'Create a category using the button below.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  96,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final category = visible[index];
                      final budget = budgetByCategory[category.id] ?? 0;
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          leading: CategoryAvatar(
                            iconName: category.iconName,
                            colorValue: category.colorValue,
                          ),
                          title: Text(category.name),
                          subtitle: Text(
                            '${category.type.label}'
                            '${budget > 0 ? '  ·  ${Money.format(budget)} budget' : ''}',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) {
                              if (action == 'edit') {
                                _openForm(existing: category);
                              } else {
                                _delete(category, allCategories);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: visible.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New category'),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
      ),
    );
  }
}
