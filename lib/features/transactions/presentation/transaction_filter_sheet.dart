import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/domain/enums.dart';
import '../../../core/theme/app_spacing.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../viewmodels/transactions_viewmodel.dart';

class TransactionFilterSheet extends ConsumerStatefulWidget {
  const TransactionFilterSheet({super.key});

  @override
  ConsumerState<TransactionFilterSheet> createState() =>
      _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends ConsumerState<TransactionFilterSheet> {
  late bool _allTime;
  late TransactionType? _type;
  late String? _categoryId;
  late PaymentMethod? _payment;
  late DateTime? _from;
  late DateTime? _to;
  late TransactionSort _sort;
  late bool _uncategorisedOnly;

  @override
  void initState() {
    super.initState();
    final filters = ref.read(transactionFiltersProvider);
    _allTime = filters.allTime;
    _type = filters.type;
    _categoryId = filters.categoryId;
    _payment = filters.paymentMethod;
    _from = filters.from;
    _to = filters.to;
    _sort = filters.sort;
    _uncategorisedOnly = filters.uncategorisedOnly;
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: _from != null && _to != null
          ? DateTimeRange(start: _from!, end: _to!)
          : null,
      helpText: 'Select date range',
    );
    if (picked != null && mounted) {
      setState(() {
        _from = picked.start;
        _to = picked.end;
      });
    }
  }

  void _apply() {
    final notifier = ref.read(transactionFiltersProvider.notifier);
    notifier
      ..setAllTime(_allTime)
      ..setType(_type)
      ..setCategory(_categoryId)
      ..setPaymentMethod(_payment)
      ..setRange(_from, _to)
      ..setSort(_sort)
      ..setUncategorisedOnly(_uncategorisedOnly);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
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
            Text('Filter & sort', style: theme.textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.lg),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('This month')),
                ButtonSegment(value: true, label: Text('All time')),
              ],
              selected: {_allTime},
              onSelectionChanged: (value) =>
                  setState(() => _allTime = value.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            DropdownButtonFormField<TransactionType?>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Transaction type'),
              items: const [
                DropdownMenuItem(value: null, child: Text('Any type')),
                DropdownMenuItem(
                  value: TransactionType.expense,
                  child: Text('Expenses'),
                ),
                DropdownMenuItem(
                  value: TransactionType.income,
                  child: Text('Income'),
                ),
              ],
              onChanged: (value) => setState(() => _type = value),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String?>(
              initialValue: _categoryId,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                const DropdownMenuItem(value: null, child: Text('All categories')),
                for (final category in categories)
                  DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name),
                  ),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<PaymentMethod?>(
              initialValue: _payment,
              decoration: const InputDecoration(labelText: 'Payment method'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Any method')),
                for (final method in PaymentMethod.values)
                  DropdownMenuItem(
                    value: method,
                    child: Text(method.label),
                  ),
              ],
              onChanged: (value) => setState(() => _payment = value),
            ),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Only uncategorised'),
              subtitle: const Text('Transactions without a category'),
              value: _uncategorisedOnly,
              onChanged: (value) =>
                  setState(() => _uncategorisedOnly = value),
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.date_range_rounded),
              title: Text(
                _from == null || _to == null
                    ? 'Any date range'
                    : '${_from!.day}/${_from!.month} – ${_to!.day}/${_to!.month}',
              ),
              trailing: _from == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () =>
                          setState(() => _from = _to = null),
                    ),
              onTap: _pickRange,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Sort by', style: theme.textTheme.titleSmall),
            for (final option in TransactionSort.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(option.label),
                trailing: _sort == option
                    ? Icon(
                        Icons.check_circle_rounded,
                        color: theme.colorScheme.primary,
                        size: 20,
                      )
                    : null,
                onTap: () => setState(() => _sort = option),
              ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ref.read(transactionFiltersProvider.notifier).reset();
                      Navigator.of(context).pop();
                    },
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: _apply,
                    child: const Text('Apply'),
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
