import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/app_date.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../domain/analytics_report.dart';

enum AnalyticsPreset {
  thisMonth('This month'),
  last3Months('3 months'),
  last6Months('6 months'),
  thisYear('This year'),
  allTime('All time'),
  custom('Custom');

  const AnalyticsPreset(this.label);
  final String label;
}

class AnalyticsRange {
  const AnalyticsRange({
    this.preset = AnalyticsPreset.last6Months,
    this.custom,
  });

  final AnalyticsPreset preset;
  final DateTimeRange? custom;

  AnalyticsRange copyWith({
    AnalyticsPreset? preset,
    DateTimeRange? custom,
  }) =>
      AnalyticsRange(
        preset: preset ?? this.preset,
        custom: custom,
      );

  (DateTime, DateTime) bounds(DateTime month, DateTime now) {
    switch (preset) {
      case AnalyticsPreset.thisMonth:
        return (
          AppDate.monthStart(month),
          AppDate.nextMonthStart(month)
        );
      case AnalyticsPreset.last3Months:
        return (
          AppDate.shiftMonth(AppDate.monthStart(month), -2),
          AppDate.nextMonthStart(month)
        );
      case AnalyticsPreset.last6Months:
        return (
          AppDate.shiftMonth(AppDate.monthStart(month), -5),
          AppDate.nextMonthStart(month)
        );
      case AnalyticsPreset.thisYear:
        return (DateTime(now.year), DateTime(now.year + 1));
      case AnalyticsPreset.allTime:
        return (DateTime(2020), now.add(const Duration(days: 1)));
      case AnalyticsPreset.custom:
        if (custom == null) {
          return (AppDate.monthStart(month), AppDate.nextMonthStart(month));
        }
        return (
          AppDate.startOfDay(custom!.start),
          AppDate.startOfDay(custom!.end).add(const Duration(days: 1)),
        );
    }
  }
}

final analyticsRangeProvider =
    NotifierProvider<AnalyticsRangeNotifier, AnalyticsRange>(
  AnalyticsRangeNotifier.new,
);

class AnalyticsRangeNotifier extends Notifier<AnalyticsRange> {
  @override
  AnalyticsRange build() => const AnalyticsRange();

  void setPreset(AnalyticsPreset preset) =>
      state = AnalyticsRange(preset: preset);

  void setCustom(DateTimeRange range) => state = AnalyticsRange(
        preset: AnalyticsPreset.custom,
        custom: range,
      );
}

final analyticsReportProvider = Provider<AnalyticsReport>((ref) {
  final range = ref.watch(analyticsRangeProvider);
  final month = ref.watch(selectedMonthProvider);
  final now = DateTime.now();
  final (start, end) = range.bounds(month, now);
  final rows = ref.watch(allTransactionsProvider).value ?? const [];
  final categories = ref.watch(categoriesProvider).value ?? const [];

  return AnalyticsCalculator.compute(
    rows: rows,
    allRows: rows,
    startInclusive: start,
    endExclusive: end,
    categories: categories,
    now: now,
  );
});
