import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/database/app_database.dart';
import '../../../core/domain/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/transaction_tile.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../viewmodels/transactions_viewmodel.dart';
import 'transaction_detail_sheet.dart';
import 'transaction_filter_sheet.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() =>
      _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(transactionFiltersProvider).query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openFilters() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const TransactionFilterSheet(),
    );
  }

  void _openDetail(TransactionRow row) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TransactionDetailSheet(transaction: row),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final month = ref.watch(selectedMonthProvider);
    final filters = ref.watch(transactionFiltersProvider);

    ref.listen<TransactionFilters>(transactionFiltersProvider, (previous, next) {
      if (previous?.query != next.query && _search.text != next.query) {
        _search.text = next.query;
      }
    });

    final historyAsync = ref.watch(historyTransactionsProvider);
    final rawRows = historyAsync.value ?? const <TransactionRow>[];
    final rows = ref.watch(filteredTransactionsProvider(rawRows));
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final categoryLookup = {for (final c in categories) c.id: c};

    final expense = rows
        .where((r) => r.type.isExpense)
        .fold<int>(0, (sum, r) => sum + r.amountMinor);
    final income = rows
        .where((r) => r.type.isIncome)
        .fold<int>(0, (sum, r) => sum + r.amountMinor);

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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        AppStrings.transactions,
                        style: theme.textTheme.displayMedium,
                      ),
                    ),
                    Badge(
                      isLabelVisible: filters.activeCount > 0,
                      label: Text('${filters.activeCount}'),
                      child: IconButton.filledTonal(
                        onPressed: _openFilters,
                        icon: const Icon(Icons.tune_rounded),
                        tooltip: 'Filter and sort',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  filters.allTime
                      ? 'All time  ·  ${rows.length} entries'
                      : '${AppDate.monthLabel(month)}  ·  ${rows.length} entries',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: _search,
                  onChanged: (value) =>
                      ref.read(transactionFiltersProvider.notifier).setQuery(value),
                  decoration: InputDecoration(
                    hintText: 'Search by name, merchant, category or note',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => ref
                                .read(transactionFiltersProvider.notifier)
                                .setQuery(''),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: filters.type == null,
                      onSelected: (_) => ref
                          .read(transactionFiltersProvider.notifier)
                          .setType(null),
                    ),
                    _FilterChip(
                      label: 'Expenses',
                      selected: filters.type == TransactionType.expense,
                      onSelected: (_) => ref
                          .read(transactionFiltersProvider.notifier)
                          .setType(TransactionType.expense),
                    ),
                    _FilterChip(
                      label: 'Income',
                      selected: filters.type == TransactionType.income,
                      onSelected: (_) => ref
                          .read(transactionFiltersProvider.notifier)
                          .setType(TransactionType.income),
                    ),
                    _FilterChip(
                      label: 'Uncategorised',
                      selected: filters.uncategorisedOnly,
                      onSelected: (selected) => ref
                          .read(transactionFiltersProvider.notifier)
                          .setUncategorisedOnly(selected),
                    ),
                    if (filters.hasActive)
                      TextButton(
                        onPressed: () => ref
                            .read(transactionFiltersProvider.notifier)
                            .reset(),
                        child: const Text('Clear all'),
                      ),
                  ],
                ),
                if (filters.hasActive) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Sorted by ${filters.sort.label}'
                    '${filters.categoryId != null ? ' · category filtered' : ''}'
                    '${filters.paymentMethod != null ? ' · method filtered' : ''}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryPill(
                    label: 'Spent',
                    value: Money.format(expense, compact: true),
                    color: AppColors.expense,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _SummaryPill(
                    label: 'Earned',
                    value: Money.format(income, compact: true),
                    color: AppColors.income,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (historyAsync.isLoading)
          const SliverFillRemaining(
            child: Center(child: CircularProgressIndicator()),
          )
        else if (rows.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              iconName: 'receipt',
              title: AppStrings.noDataYet,
              message: _search.text.isNotEmpty
                  ? 'No transactions match “${_search.text}”.'
                  : filters.hasActive
                      ? 'No transactions match these filters.'
                      : filters.allTime
                          ? 'Add a transaction to start your history.'
                          : AppStrings.noTransactionsMonth,
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final row = rows[index];
                  final previous = index == 0
                      ? null
                      : DateTime.fromMillisecondsSinceEpoch(
                          rows[index - 1].transactionDate);
                  final date =
                      DateTime.fromMillisecondsSinceEpoch(row.transactionDate);
                  final showDate = previous == null ||
                      previous.year != date.year ||
                      previous.month != date.month ||
                      previous.day != date.day;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (showDate)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.md,
                            0,
                            AppSpacing.xs,
                          ),
                          child: Text(
                            AppDate.dayLabel(date),
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                      TransactionTile(
                        transaction: row,
                        category: categoryLookup[row.categoryId],
                        onTap: () => _openDetail(row),
                      ),
                    ],
                  );
                },
                childCount: rows.length,
              ),
            ),
          ),
      ],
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
    final colorScheme = Theme.of(context).colorScheme;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      labelStyle: TextStyle(
        color: selected ? colorScheme.onPrimaryContainer : colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: colorScheme.surfaceContainerLow,
      selectedColor: colorScheme.primaryContainer,
      side: BorderSide(
        color: selected
            ? Colors.transparent
            : colorScheme.outlineVariant.withValues(alpha: 0.6),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.chipRadius),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
