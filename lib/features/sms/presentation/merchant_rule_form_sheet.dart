import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/theme/app_spacing.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../viewmodels/sms_controller.dart';

class MerchantRuleFormSheet extends ConsumerStatefulWidget {
  const MerchantRuleFormSheet({super.key, this.existing});

  final MerchantMappingRow? existing;

  @override
  ConsumerState<MerchantRuleFormSheet> createState() =>
      _MerchantRuleFormSheetState();
}

class _MerchantRuleFormSheetState extends ConsumerState<MerchantRuleFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _merchant = TextEditingController();
  late String _categoryId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _merchant.text = existing?.displayName ?? '';
    _categoryId = existing?.categoryId ?? 'cat_food';
  }

  @override
  void dispose() {
    _merchant.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(merchantRulesRepositoryProvider);
    final existing = widget.existing;
    if (existing != null) {
      await repo.updateRule(existing, _categoryId);
    } else {
      await repo.createRule(
        merchantKey: _merchant.text,
        displayName: _merchant.text,
        categoryId: _categoryId,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove rule for ${existing.displayName}?'),
        content: const Text('Future detections will suggest no category.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(merchantRulesRepositoryProvider).deleteRule(existing.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final expenseCategories = categories.where((c) => !c.isArchived).toList();
    if (!expenseCategories.any((c) => c.id == _categoryId) &&
        expenseCategories.isNotEmpty) {
      _categoryId = expenseCategories.first.id;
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
                widget.existing == null ? 'New merchant rule' : 'Edit merchant rule',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                controller: _merchant,
                autofocus: widget.existing == null,
                decoration: const InputDecoration(
                  labelText: 'Merchant name',
                  hintText: 'e.g. Swiggy',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Enter a merchant name'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: _categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final category in expenseCategories)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _categoryId = value ?? _categoryId),
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  if (widget.existing != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _delete,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE5484D),
                        ),
                        child: const Text('Remove'),
                      ),
                    ),
                  if (widget.existing != null) const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: _save,
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
