import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../domain/analytics_report.dart';

double _niceStep(double maxValue) {
  if (maxValue <= 0) return 1;
  final raw = maxValue / 4;
  final exponent = (math.log(raw) / math.ln10).floor();
  final magnitude = math.pow(10, exponent).toDouble();
  final normalized = raw / magnitude;
  final nice = normalized <= 1
      ? 1.0
      : normalized <= 2
          ? 2.0
          : normalized <= 5
              ? 5.0
              : 10.0;
  return nice * magnitude;
}

class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.points});

  final List<MonthlyPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (points.isEmpty) return const SizedBox.shrink();
    final max = points
        .map((p) => p.incomeMinor > p.expenseMinor ? p.incomeMinor : p.expenseMinor)
        .reduce((a, b) => a > b ? a : b);
    final step = _niceStep(Money.toRupees(max) * 1.15 + 100);
    final maxY = step * 4;

    return SizedBox(
      height: 220,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                final point = points[groupIndex];
                final label = rodIndex == 0 ? 'Spent' : 'Earned';
                final value = rodIndex == 0
                    ? point.expenseMinor
                    : point.incomeMinor;
                return BarTooltipItem(
                  '$label\n${Money.format(value)}',
                  const TextStyle(color: Colors.white, fontSize: 12),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Text(
                    points[index].label,
                    style: theme.textTheme.labelSmall,
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                interval: step,
                getTitlesWidget: (value, meta) => Text(
                  Money.formatAxis(value),
                  style: theme.textTheme.labelSmall,
                  textAlign: TextAlign.right,
                ),
              ),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: step,
            getDrawingHorizontalLine: (_) => FlLine(
              color: theme.dividerColor.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: Money.toRupees(points[i].expenseMinor),
                    color: AppColors.expense,
                    width: 9,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                  BarChartRodData(
                    toY: Money.toRupees(points[i].incomeMinor),
                    color: AppColors.income,
                    width: 9,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ],
                barsSpace: 3,
              ),
          ],
        ),
      ),
    );
  }
}

class WeeklySpendingChart extends StatelessWidget {
  const WeeklySpendingChart({super.key, required this.points});

  final List<WeeklyPoint> points;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (points.isEmpty) return const SizedBox.shrink();
    final max = points
        .map((p) => p.expenseMinor)
        .reduce((a, b) => a > b ? a : b);
    final step = _niceStep(Money.toRupees(max) * 1.15 + 100);
    final maxY = step * 4;

    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY,
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, index, rod, rodIndex) => BarTooltipItem(
                Money.format(points[index].expenseMinor),
                const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Text(
                    points[index].label,
                    style: theme.textTheme.labelSmall,
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 48,
                interval: step,
                getTitlesWidget: (value, meta) => Text(
                  Money.formatAxis(value),
                  style: theme.textTheme.labelSmall,
                  textAlign: TextAlign.right,
                ),
              ),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: step,
            getDrawingHorizontalLine: (_) => FlLine(
              color: theme.dividerColor.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: Money.toRupees(points[i].expenseMinor),
                    color: AppColors.seed,
                    width: 18,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(6),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class CategoryPieChart extends StatelessWidget {
  const CategoryPieChart({super.key, required this.categories});

  final List<CategoryTotal> categories;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 200,
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: 52,
          sections: [
            for (final category in categories)
              PieChartSectionData(
                value: category.amountMinor.toDouble(),
                color: Color(category.colorValue),
                radius: 32,
                showTitle: false,
              ),
          ],
        ),
      ),
    );
  }
}
