import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../../settings/viewmodels/settings_viewmodel.dart';
import '../../sms/viewmodels/sms_controller.dart';
import '../data/transactions_repository.dart';

/// One form for both creating and editing a transaction. Passing [existing]
/// switches it to edit mode and preserves all SMS/dedupe metadata.
class TransactionFormSheet extends ConsumerStatefulWidget {
  const TransactionFormSheet({
    super.key,
    this.initialType = TransactionType.expense,
    this.existing,
  });

  final TransactionType initialType;
  final TransactionRow? existing;

  @override
  ConsumerState<TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _title = TextEditingController();
  final _merchant = TextEditingController();
  final _description = TextEditingController();
  final _notes = TextEditingController();

  late TransactionType _type;
  late PaymentMethod _payment;
  late String _categoryId;
  late String? _bankAccountId;
  late DateTime _date;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _type = existing.type;
      _payment = existing.paymentMethod;
      _categoryId = existing.categoryId ?? _defaultCategory(existing.type);
      _bankAccountId = existing.bankAccountId;
      _date = DateTime.fromMillisecondsSinceEpoch(existing.transactionDate);
      _amount.text = Money.toRupees(existing.amountMinor)
          .toStringAsFixed(existing.amountMinor % 100 == 0 ? 0 : 2);
      _title.text = existing.title;
      _merchant.text = existing.merchantName ?? '';
      _description.text = existing.description ?? '';
      _notes.text = existing.notes ?? '';
    } else {
      _type = widget.initialType;
      _payment = PaymentMethod.upi;
      _categoryId = _defaultCategory(_type);
      _bankAccountId = null;
      _date = DateTime.now();
    }
  }

  static String _defaultCategory(TransactionType type) =>
      type.isExpense ? 'cat_food' : 'cat_salary';

  @override
  void dispose() {
    _amount.dispose();
    _title.dispose();
    _merchant.dispose();
    _description.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 2),
    );
    if (picked != null && mounted) {
      setState(() {
        final time = TimeOfDay.fromDateTime(_date);
        _date = DateTime(
          picked.year,
          picked.month,
          picked.day,
          time.hour,
          time.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amountMinor = Money.parse(_amount.text);
    if (amountMinor == null || amountMinor <= 0) return;

    final merchant = _merchant.text.trim();
    final typedTitle = _title.text.trim();
    final categoryName = ref
        .read(categoriesProvider)
        .value
        ?.where((category) => category.id == _categoryId)
        .map((category) => category.name)
        .cast<String?>()
        .firstOrNull;
    final title = typedTitle.isNotEmpty
        ? typedTitle
        : merchant.isNotEmpty
            ? merchant
            : categoryName ?? (_type.isIncome ? 'Income' : 'Expense');

    final input = NewTransaction(
      title: title,
      amountMinor: amountMinor,
      type: _type,
      categoryId: _categoryId,
      paymentMethod: _payment,
      date: _date,
      merchantName: merchant.isEmpty ? null : merchant,
      description: _description.text.isEmpty ? null : _description.text,
      notes: _notes.text.isEmpty ? null : _notes.text,
      bankAccountId: _bankAccountId,
    );

    FocusScope.of(context).unfocus();
    try {
      final repo = ref.read(transactionsRepositoryProvider);
      if (_isEdit) {
        await repo.updateFields(widget.existing!.id, input);
      } else {
        await repo.add(input);
      }
      ref.read(selectedMonthProvider.notifier).select(_date);
      if (input.merchantName != null && input.categoryId != null) {
        await ref
            .read(merchantRulesRepositoryProvider)
            .learn(input.merchantName!, input.categoryId!);
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not ${_isEdit ? 'update' : 'save'} the transaction.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoriesAsync = ref.watch(categoriesProvider);
    final categories = categoriesAsync.value
            ?.where((c) => c.type == _type && !c.isArchived)
            .toList() ??
        const <CategoryRow>[];

    if (categories.isNotEmpty && !categories.any((c) => c.id == _categoryId)) {
      _categoryId = categories.first.id;
    }

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _formKey,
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
              Text(
                _isEdit ? 'Edit transaction' : 'New transaction',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              SegmentedButton<TransactionType>(
                segments: const [
                  ButtonSegment(
                    value: TransactionType.expense,
                    label: Text('Expense'),
                  ),
                  ButtonSegment(
                    value: TransactionType.income,
                    label: Text('Income'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (values) {
                  setState(() {
                    _type = values.first;
                    _categoryId = _defaultCategory(_type);
                  });
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹ ',
                  hintText: '0.00',
                ),
                validator: (value) {
                  if (value == null || Money.parse(value) == null) {
                    return 'Enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _title,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Title (optional)',
                  hintText: 'e.g. Lunch with friends',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: categories.isEmpty ? null : _categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final category in categories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _categoryId = value ?? _categoryId),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<PaymentMethod>(
                initialValue: _payment,
                decoration: const InputDecoration(labelText: 'Payment method'),
                items: [
                  for (final method in PaymentMethod.values)
                    DropdownMenuItem(value: method, child: Text(method.label)),
                ],
                onChanged: (value) =>
                    setState(() => _payment = value ?? _payment),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _bankAccountId,
                decoration: const InputDecoration(labelText: 'Bank account'),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Uncategorised'),
                  ),
                  for (final account
                      in (ref.watch(preferencesControllerProvider).value
                              ?.bankAccounts ??
                          const []))
                    DropdownMenuItem(value: account.id, child: Text(account.name)),
                ],
                onChanged: (value) => setState(() => _bankAccountId = value),
              ),
              const SizedBox(height: AppSpacing.md),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_rounded),
                title: Text(AppDate.fullDayLabel(_date)),
                trailing: const Text('Change'),
                onTap: _pickDate,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _merchant,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Merchant (optional)'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _description,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _notes,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes (optional)'),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: _save,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(_isEdit ? 'Save changes' : 'Save transaction'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
