import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/category_avatar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/section_header.dart';
import '../../budgets/viewmodels/budgets_viewmodel.dart';
import '../viewmodels/analytics_viewmodel.dart';
import 'charts.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final current = ref.read(analyticsRangeProvider).custom;
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: current,
      helpText: 'Choose a reporting range',
    );
    if (picked != null) {
      ref.read(analyticsRangeProvider.notifier).setCustom(picked);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final report = ref.watch(analyticsReportProvider);
    final range = ref.watch(analyticsRangeProvider);
    final overall = ref.watch(overallBudgetProvider);

    final change = report.monthOverMonthChange;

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
                Text('Analytics', style: theme.textTheme.displayMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  range.preset == AnalyticsPreset.custom
                      ? '${AppDate.dayLabel(report.startInclusive)} – '
                          '${AppDate.dayLabel(report.endExclusive.subtract(const Duration(days: 1)))}'
                      : '${AppDate.monthLabel(report.startInclusive)} – '
                          '${AppDate.monthLabel(report.endExclusive.subtract(const Duration(days: 1)))}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final preset in AnalyticsPreset.values)
                        if (preset != AnalyticsPreset.custom)
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: FilterChip(
                              label: Text(preset.label),
                              selected: range.preset == preset,
                              showCheckmark: false,
                              onSelected: (_) => ref
                                  .read(analyticsRangeProvider.notifier)
                                  .setPreset(preset),
                            ),
                          ),
                      FilterChip(
                        label: const Text('Custom'),
                        selected: range.preset == AnalyticsPreset.custom,
                        showCheckmark: false,
                        onSelected: (_) => _pickRange(context, ref),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 1.5,
              children: [
                _MetricCard(
                  label: 'Total spent',
                  value: Money.format(report.expenseMinor, compact: true),
                  icon: Icons.trending_down_rounded,
                  color: AppColors.expense,
                ),
                _MetricCard(
                  label: 'Total earned',
                  value: Money.format(report.incomeMinor, compact: true),
                  icon: Icons.trending_up_rounded,
                  color: AppColors.income,
                ),
                _MetricCard(
                  label: 'Average daily spend',
                  value: Money.format(report.averageDailyMinor),
                  icon: Icons.today_rounded,
                  color: AppColors.info,
                ),
                _MetricCard(
                  label: 'Net result',
                  value: Money.formatSigned(report.netMinor),
                  icon: Icons.account_balance_wallet_rounded,
                  color: report.netMinor >= 0 ? AppColors.income : AppColors.expense,
                ),
              ],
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
            child: SectionHeader(
              title: 'Income vs expense',
              subtitle: '${report.monthly.length} months in this range',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppCard(
              child: report.monthly.isEmpty
                  ? const EmptyState(
                      iconName: 'pie',
                      title: 'No data in this range',
                      message: 'Try a wider date range.',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TrendChart(points: report.monthly),
                        const SizedBox(height: AppSpacing.md),
                        const _Legend(
                          items: [
                            (AppColors.expense, 'Spent'),
                            (AppColors.income, 'Earned'),
                          ],
                        ),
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
            child: const SectionHeader(
              title: 'Weekly spending',
              subtitle: 'Weeks starting Monday',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppCard(
              child: report.weekly.isEmpty
                  ? const EmptyState(
                      iconName: 'calendar',
                      title: 'No weekly data',
                      message: 'Add an expense to see weekly spending.',
                    )
                  : WeeklySpendingChart(points: report.weekly),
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
              title: 'Category mix',
              subtitle: 'Where your money went',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppCard(
              child: report.categories.isEmpty
                  ? const EmptyState(
                      iconName: 'pie',
                      title: 'No expenses to chart',
                      message: 'Add an expense to see your spending mix.',
                    )
                  : Column(
                      children: [
                        CategoryPieChart(categories: report.topCategories),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.sm,
                          children: [
                            for (final category in report.topCategories)
                              _LegendItem(
                                label: category.name,
                                value: Money.format(
                                  category.amountMinor,
                                  compact: true,
                                ),
                                color: Color(category.colorValue),
                              ),
                          ],
                        ),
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
            child: const SectionHeader(title: 'Highest spending categories'),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppCard(
              child: report.topCategories.isEmpty
                  ? const EmptyState(
                      iconName: 'category',
                      title: 'No categories yet',
                      message: 'Category totals appear after your first expense.',
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < report.topCategories.length; i++)
                          _RankRow(
                            rank: i + 1,
                            avatar: CategoryAvatar(
                              iconName: report.topCategories[i].iconName,
                              colorValue: report.topCategories[i].colorValue,
                              size: 38,
                              iconSize: 18,
                            ),
                            label: report.topCategories[i].name,
                            detail: '${report.topCategories[i].count} transactions',
                            value: Money.format(
                              report.topCategories[i].amountMinor,
                            ),
                          ),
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
            child: const SectionHeader(
              title: 'Most frequent merchants',
              subtitle: 'From merchant names on your expenses',
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppCard(
              child: report.topMerchants.isEmpty
                  ? const EmptyState(
                      iconName: 'info',
                      title: 'No merchants recorded',
                      message: 'Add a merchant name to an expense to see it here.',
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < report.topMerchants.length; i++)
                          _RankRow(
                            rank: i + 1,
                            avatar: CircleAvatar(
                              backgroundColor:
                                  theme.colorScheme.primaryContainer,
                              child: Text(
                                report.topMerchants[i].name[0],
                                style: TextStyle(
                                  color: theme.colorScheme.onPrimaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            label: report.topMerchants[i].name,
                            detail: '${report.topMerchants[i].count} payments',
                            value: Money.format(
                              report.topMerchants[i].totalMinor,
                              compact: true,
                            ),
                          ),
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
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Month over month', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    change == null
                        ? 'No previous month to compare yet.'
                        : '${change >= 0 ? '+' : '−'}${change.abs().toStringAsFixed(1)}% '
                            'vs ${Money.format(report.previousMonthExpenseMinor)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: change == null
                          ? null
                          : change > 0
                              ? AppColors.expense
                              : AppColors.income,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Last month: ${Money.format(report.lastMonthExpenseMinor)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Budget utilization',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    overall != null
                        ? '${(overall.rawUtilization * 100).toStringAsFixed(0)}% of '
                            '${Money.format(overall.effectiveBudgetMinor)} used'
                        : 'Set a monthly budget to track utilization.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (overall != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: overall.utilization,
                        minHeight: 10,
                        color: overall.hasWarning
                            ? AppColors.warning
                            : AppColors.seed,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            child: Text(
              'Report generated locally from ${report.transactionCount} '
              'transactions · ${AppDate.timeLabel(now)}',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.items});

  final List<(Color, String)> items;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.lg,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: item.$1,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(item.$2, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          '$label · $value',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.avatar,
    required this.label,
    required this.detail,
    required this.value,
  });

  final int rank;
  final Widget avatar;
  final String label;
  final String detail;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: Text(
              '$rank',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          avatar,
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(detail, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
