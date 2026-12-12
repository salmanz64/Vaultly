import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/budgets_dao.dart';
import '../../../core/di/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/budget_meter.dart';
import '../../../shared/widgets/category_avatar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/section_header.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../domain/budget_status.dart';
import '../viewmodels/budget_history_viewmodel.dart';
import '../viewmodels/budgets_viewmodel.dart';
import 'budget_edit_sheet.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  void _editOverall(
    BuildContext context,
    WidgetRef ref,
    BudgetSnapshot? current,
    bool isRecurring,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BudgetEditSheet(
        month: ref.read(selectedMonthProvider),
        snapshot: current,
        isRecurring: isRecurring,
      ),
    );
  }

  void _editCategory(
    BuildContext context,
    WidgetRef ref,
    BudgetSnapshot? current,
    List<CategoryRow> categories,
    bool isRecurring,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BudgetEditSheet(
        month: ref.read(selectedMonthProvider),
        snapshot: current,
        categories: categories,
        isRecurring: isRecurring,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final month = ref.watch(selectedMonthProvider);
    final snapshots = ref.watch(budgetSnapshotsProvider);
    final overall = ref.watch(overallBudgetProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final recurringScopes = (ref.watch(recurringBudgetsProvider).value ?? const [])
        .map((template) => template.scopeKey)
        .toSet();
    final history = ref.watch(monthlyBudgetHistoryProvider);

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(AppStrings.budgets, style: theme.textTheme.displayMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${AppDate.monthLabel(month)}  ·  ${AppDate.monthRangeLabel(month)}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                _MonthSwitcher(
                  month: month,
                  onPrevious: () =>
                      ref.read(selectedMonthProvider.notifier).previous(),
                  onNext: () => ref.read(selectedMonthProvider.notifier).next(),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: overall == null
                ? AppCard(
                    color: theme.colorScheme.primaryContainer
                        .withValues(alpha: 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Overall monthly budget',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Set a limit for ${AppDate.monthLabel(month)} to see '
                          'exactly how much you can still spend.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        FilledButton.icon(
                          onPressed: () => _editOverall(
                            context,
                            ref,
                            null,
                            recurringScopes.contains(BudgetsDao.overallScope),
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Set budget'),
                        ),
                      ],
                    ),
                  )
                : AppCard(
                    color: theme.colorScheme.primaryContainer
                        .withValues(alpha: 0.35),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Overall monthly budget',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  if (recurringScopes
                                      .contains(BudgetsDao.overallScope))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        '↻  Repeats every month',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: AppSpacing.md),
                                  Text(
                                    Money.format(overall.remainingMinor.abs()),
                                    style: theme.textTheme.displaySmall?.copyWith(
                                      color: overall.remainingMinor < 0
                                          ? AppColors.expense
                                          : AppColors.income,
                                    ),
                                  ),
                                  Text(
                                    overall.remainingMinor < 0
                                        ? 'over budget'
                                        : 'left to spend',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            IconButton.filledTonal(
                              onPressed: () =>
                                  _editOverall(
                                    context,
                                    ref,
                                    overall,
                                    recurringScopes
                                        .contains(BudgetsDao.overallScope),
                                  ),
                              icon: const Icon(Icons.edit_rounded),
                              tooltip: 'Edit budget',
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        BudgetMeter(
                          spentMinor: overall.spentMinor,
                          budgetMinor: overall.effectiveBudgetMinor,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${(overall.rawUtilization * 100).toStringAsFixed(0)}% used',
                              style: theme.textTheme.bodySmall,
                            ),
                            if (overall.carriedInMinor > 0)
                              Text(
                                '+${Money.format(overall.carriedInMinor)} carried in',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.income,
                                ),
                              ),
                          ],
                        ),
                        if (overall.hasWarning) ...[
                          const SizedBox(height: AppSpacing.md),
                          _WarningBanner(snapshot: overall),
                        ],
                      ],
                    ),
                  ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Category budgets',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      _editCategory(
                        context,
                        ref,
                        null,
                        categories,
                        false,
                      ),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add'),
                ),
              ],
            ),
          ),
        ),
        if (snapshots.length <= (overall == null ? 0 : 1))
          SliverToBoxAdapter(
            child: EmptyState(
              iconName: 'pie',
              title: AppStrings.noBudgets,
              message: 'Give your biggest spending categories a monthly limit.',
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final snapshot = snapshots[index];
                  if (snapshot.isOverall) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: AppCard(
                      child: Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CategoryAvatar(
                                iconName: snapshot.iconName,
                                colorValue: snapshot.colorValue,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    snapshot.name,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    _editCategory(
                                      context,
                                      ref,
                                      snapshot,
                                      categories,
                                      recurringScopes
                                          .contains(snapshot.budget.scopeKey),
                                    );
                                  } else {
                                    ref
                                        .read(budgetsRepositoryProvider)
                                        .remove(snapshot.budget.id);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(
                                    value: 'remove',
                                    child: Text('Remove budget'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (recurringScopes
                              .contains(snapshot.budget.scopeKey))
                            Padding(
                              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                              child: Text(
                                '↻  Repeats every month',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.md),
                          BudgetMeter(
                            spentMinor: snapshot.spentMinor,
                            budgetMinor: snapshot.effectiveBudgetMinor,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${(snapshot.rawUtilization * 100).toStringAsFixed(0)}% used',
                                style: theme.textTheme.bodySmall,
                              ),
                              if (snapshot.carriedInMinor > 0)
                                Text(
                                  '+${Money.format(snapshot.carriedInMinor)} carried in',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.income,
                                  ),
                                ),
                            ],
                          ),
                          if (snapshot.hasWarning) ...[
                            const SizedBox(height: AppSpacing.md),
                            _WarningBanner(snapshot: snapshot),
                          ],
                        ],
                      ),
                    ),
                  );
                },
                childCount: snapshots.length,
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              0,
            ),
            child: const SectionHeader(
              title: 'Month by month',
              subtitle: 'Remaining balance for each month (tap to open)',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: ref.watch(budgetHistoryScopeProvider),
                    decoration: const InputDecoration(
                      labelText: 'Show history for',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: BudgetsDao.overallScope,
                        child: Text('Overall budget'),
                      ),
                      for (final category in categories)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(budgetHistoryScopeProvider.notifier)
                            .select(value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final entry in history)
                    _HistoryRow(
                      entry: entry,
                      selected: AppDate.isSameMonth(entry.month, month),
                      onTap: () => ref
                          .read(selectedMonthProvider.notifier)
                          .select(entry.month),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final MonthlyBudgetHistory entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remaining = entry.remainingMinor;
    final color = !entry.hasBudget
        ? theme.colorScheme.onSurfaceVariant
        : remaining < 0
            ? AppColors.expense
            : AppColors.income;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      leading: Container(
        width: 44,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
        ),
        child: Text(
          AppDate.shortMonthLabel(entry.month),
          textAlign: TextAlign.center,
          style: theme.textTheme.labelMedium?.copyWith(
            color: selected ? theme.colorScheme.onPrimaryContainer : null,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(
        entry.hasBudget
            ? '${Money.format(entry.budgetMinor)} budget'
            : 'No budget set',
        style: theme.textTheme.bodyMedium,
      ),
      subtitle: Text(
        '${Money.format(entry.spentMinor)} spent',
        style: theme.textTheme.bodySmall,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            entry.hasBudget
                ? '${remaining < 0 ? '−' : ''}${Money.format(remaining.abs())}'
                : '—',
            style: theme.textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            !entry.hasBudget
                ? ''
                : entry.withinLimit
                    ? 'left'
                    : 'over budget',
            style: theme.textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.snapshot});

  final BudgetSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOver = snapshot.threshold == BudgetThreshold.exceeded;
    final isLimit = snapshot.threshold == BudgetThreshold.reached100;
    final color = isOver
        ? AppColors.expense
        : isLimit
            ? AppColors.expense
            : AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
      ),
      child: Row(
        children: [
          Icon(
            isOver || isLimit
                ? Icons.error_outline_rounded
                : Icons.warning_amber_rounded,
            color: color,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '${snapshot.threshold.label} — ${snapshot.threshold.message}',
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthSwitcher extends StatelessWidget {
  const _MonthSwitcher({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton.filledTonal(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            AppDate.monthLabel(month),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton.filledTonal(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
