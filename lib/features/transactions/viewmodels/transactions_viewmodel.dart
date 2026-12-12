import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../../home/viewmodels/home_viewmodel.dart';

enum TransactionSort { dateDesc, dateAsc, amountDesc, amountAsc }

extension TransactionSortX on TransactionSort {
  String get label => switch (this) {
        TransactionSort.dateDesc => 'Newest first',
        TransactionSort.dateAsc => 'Oldest first',
        TransactionSort.amountDesc => 'Highest amount',
        TransactionSort.amountAsc => 'Lowest amount',
      };
}

const _unset = Object();

class TransactionFilters {
  const TransactionFilters({
    this.allTime = false,
    this.query = '',
    this.type,
    this.categoryId,
    this.paymentMethod,
    this.from,
    this.to,
    this.sort = TransactionSort.dateDesc,
    this.uncategorisedOnly = false,
  });

  final bool allTime;
  final String query;
  final TransactionType? type;
  final String? categoryId;
  final PaymentMethod? paymentMethod;
  final DateTime? from;
  final DateTime? to;
  final TransactionSort sort;
  final bool uncategorisedOnly;

  static const defaults = TransactionFilters();

  bool get hasActive =>
      allTime ||
      query.isNotEmpty ||
      type != null ||
      categoryId != null ||
      paymentMethod != null ||
      from != null ||
      to != null ||
      uncategorisedOnly ||
      sort != TransactionSort.dateDesc;

  int get activeCount => [
        allTime,
        query.isNotEmpty,
        type != null,
        categoryId != null,
        paymentMethod != null,
        from != null || to != null,
        uncategorisedOnly,
      ].where((active) => active).length;

  TransactionFilters copyWith({
    Object? allTime = _unset,
    Object? query = _unset,
    Object? type = _unset,
    Object? categoryId = _unset,
    Object? paymentMethod = _unset,
    Object? from = _unset,
    Object? to = _unset,
    Object? sort = _unset,
    Object? uncategorisedOnly = _unset,
  }) =>
      TransactionFilters(
        allTime: identical(allTime, _unset) ? this.allTime : allTime as bool,
        query: identical(query, _unset) ? this.query : query as String,
        type: identical(type, _unset) ? this.type : type as TransactionType?,
        categoryId: identical(categoryId, _unset)
            ? this.categoryId
            : categoryId as String?,
        paymentMethod: identical(paymentMethod, _unset)
            ? this.paymentMethod
            : paymentMethod as PaymentMethod?,
        from: identical(from, _unset) ? this.from : from as DateTime?,
        to: identical(to, _unset) ? this.to : to as DateTime?,
        sort: identical(sort, _unset) ? this.sort : sort as TransactionSort,
        uncategorisedOnly: identical(uncategorisedOnly, _unset)
            ? this.uncategorisedOnly
            : uncategorisedOnly as bool,
      );
}

final transactionFiltersProvider =
    NotifierProvider<TransactionFiltersNotifier, TransactionFilters>(
  TransactionFiltersNotifier.new,
);

class TransactionFiltersNotifier extends Notifier<TransactionFilters> {
  @override
  TransactionFilters build() => TransactionFilters.defaults;

  void setQuery(String query) => state = state.copyWith(query: query);

  void setAllTime(bool allTime) => state = state.copyWith(allTime: allTime);

  void setType(TransactionType? type) => state = state.copyWith(type: type);

  void setCategory(String? categoryId) =>
      state = state.copyWith(categoryId: categoryId);

  void setPaymentMethod(PaymentMethod? method) =>
      state = state.copyWith(paymentMethod: method);

  void setRange(DateTime? from, DateTime? to) =>
      state = state.copyWith(from: from, to: to);

  void setSort(TransactionSort sort) => state = state.copyWith(sort: sort);

  void setUncategorisedOnly(bool value) =>
      state = state.copyWith(uncategorisedOnly: value);

  void reset() => state = TransactionFilters.defaults;
}

/// Pure filtering + sorting, independent of Riverpod, so it can be unit
/// tested and reused by any screen.
List<TransactionRow> applyTransactionFilters({
  required List<TransactionRow> rows,
  required TransactionFilters filters,
  required Map<String, String> categoryNames,
}) {
  final query = filters.query.trim().toLowerCase();
  final result = rows.where((row) {
    if (filters.type != null && row.type != filters.type) return false;
    if (filters.categoryId != null &&
        row.categoryId != filters.categoryId) {
      return false;
    }
    if (filters.paymentMethod != null &&
        row.paymentMethod != filters.paymentMethod) {
      return false;
    }
    if (filters.uncategorisedOnly && row.categoryId != null) return false;
    final date = DateTime.fromMillisecondsSinceEpoch(row.transactionDate);
    if (filters.from != null &&
        date.isBefore(
          DateTime(filters.from!.year, filters.from!.month, filters.from!.day),
        )) {
      return false;
    }
    if (filters.to != null &&
        date.isAfter(
          DateTime(
            filters.to!.year,
            filters.to!.month,
            filters.to!.day,
            23,
            59,
            59,
          ),
        )) {
      return false;
    }
    if (query.isEmpty) return true;
    return row.title.toLowerCase().contains(query) ||
        (row.merchantName ?? '').toLowerCase().contains(query) ||
        (row.categoryId != null &&
            (categoryNames[row.categoryId] ?? '').contains(query)) ||
        (row.description ?? '').toLowerCase().contains(query) ||
        (row.notes ?? '').toLowerCase().contains(query);
  }).toList();

  switch (filters.sort) {
    case TransactionSort.dateDesc:
      result.sort((a, b) => b.transactionDate.compareTo(a.transactionDate));
    case TransactionSort.dateAsc:
      result.sort((a, b) => a.transactionDate.compareTo(b.transactionDate));
    case TransactionSort.amountDesc:
      result.sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
    case TransactionSort.amountAsc:
      result.sort((a, b) => a.amountMinor.compareTo(b.amountMinor));
  }
  return result;
}

/// Raw rows can come from the selected month or from all time; filtering and
/// sorting stay identical in both cases.
final filteredTransactionsProvider =
    Provider.family<List<TransactionRow>, List<TransactionRow>>((ref, rows) {
  final filters = ref.watch(transactionFiltersProvider);
  final categories = ref.watch(categoriesProvider).value ?? const [];
  return applyTransactionFilters(
    rows: rows,
    filters: filters,
    categoryNames: {
      for (final c in categories) c.id: c.name.toLowerCase(),
    },
  );
});

/// Convenience provider used by the history screen to pick its source stream.
final historyTransactionsProvider =
    StreamProvider<List<TransactionRow>>((ref) {
  final allTime = ref.watch(transactionFiltersProvider).allTime;
  final repo = ref.watch(transactionsRepositoryProvider);
  if (allTime) return repo.watchAllConfirmed();
  return repo.watchForMonth(ref.watch(selectedMonthProvider));
});
