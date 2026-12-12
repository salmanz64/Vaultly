/// A monthly budget template. When a month has no explicit budget for a scope,
/// the template is applied automatically from [startYear]/[startMonth] onward.
class RecurringBudget {
  const RecurringBudget({
    required this.scopeKey,
    required this.categoryId,
    required this.amountMinor,
    required this.carryForward,
    required this.startYear,
    required this.startMonth,
  });

  final String scopeKey;
  final String? categoryId;
  final int amountMinor;
  final bool carryForward;
  final int startYear;
  final int startMonth;

  Map<String, dynamic> toJson() => {
        'scopeKey': scopeKey,
        'categoryId': categoryId,
        'amountMinor': amountMinor,
        'carryForward': carryForward,
        'startYear': startYear,
        'startMonth': startMonth,
      };

  factory RecurringBudget.fromJson(Map<String, dynamic> json) => RecurringBudget(
        scopeKey: json['scopeKey'] as String,
        categoryId: json['categoryId'] as String?,
        amountMinor: (json['amountMinor'] as num).toInt(),
        carryForward: json['carryForward'] as bool? ?? false,
        startYear: (json['startYear'] as num).toInt(),
        startMonth: (json['startMonth'] as num).toInt(),
      );

  bool appliesTo(DateTime month) =>
      month.year > startYear ||
      (month.year == startYear && month.month >= startMonth);
}
