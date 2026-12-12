import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/money.dart';

class BudgetMeter extends StatelessWidget {
  const BudgetMeter({
    super.key,
    required this.spentMinor,
    required this.budgetMinor,
    this.label,
    this.showAmounts = true,
  });

  final int spentMinor;
  final int budgetMinor;
  final String? label;
  final bool showAmounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = budgetMinor <= 0
        ? 0.0
        : (spentMinor / budgetMinor).clamp(0.0, 1.0).toDouble();
    final color = switch (progress) {
      >= 1.0 => AppColors.expense,
      >= 0.9 => AppColors.warning,
      >= 0.75 => AppColors.warning,
      _ => AppColors.income,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(label!, style: theme.textTheme.titleSmall),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
            color: color,
          ),
        ),
        if (showAmounts) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${Money.format(spentMinor)} spent',
                style: theme.textTheme.bodySmall,
              ),
              Text(
                budgetMinor <= 0
                    ? 'No budget set'
                    : '${Money.format(budgetMinor - spentMinor)} left',
                style: theme.textTheme.bodySmall?.copyWith(color: color),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
