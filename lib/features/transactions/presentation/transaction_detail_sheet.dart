import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../../sms/viewmodels/sms_controller.dart';
import '../../../shared/widgets/category_avatar.dart';
import 'add_transaction_sheet.dart';

class TransactionDetailSheet extends ConsumerWidget {
  const TransactionDetailSheet({super.key, required this.transaction});

  final TransactionRow transaction;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: Text(
          '“${transaction.title}” (${Money.format(transaction.amountMinor)}) '
          'will be removed permanently. Budgets will update automatically.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(transactionsRepositoryProvider)
        .delete(transaction.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _assignCategory(BuildContext context, WidgetRef ref) async {
    final categories = ref
        .read(categoriesProvider)
        .value
        ?.where((c) => c.type == transaction.type && !c.isArchived)
        .toList() ?? const [];
    final selected = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Assign a category',
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.md),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final category in categories)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CategoryAvatar(
                          iconName: category.iconName,
                          colorValue: category.colorValue,
                          size: 40,
                          iconSize: 18,
                        ),
                        title: Text(category.name),
                        onTap: () =>
                            Navigator.pop(sheetContext, category.id),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    await ref
        .read(transactionsRepositoryProvider)
        .assignCategory(transaction.id, selected);
    if (transaction.merchantName != null) {
      await ref
          .read(merchantRulesRepositoryProvider)
          .learn(transaction.merchantName!, selected);
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  void _edit(BuildContext context) {
    Navigator.of(context).pop();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          TransactionFormSheet(existing: transaction),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final category = categories
        .where((c) => c.id == transaction.categoryId)
        .cast<CategoryRow?>()
        .firstOrNull;
    final isIncome = transaction.type.isIncome;
    final date =
        DateTime.fromMillisecondsSinceEpoch(transaction.transactionDate);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + 8,
      ),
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
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              CategoryAvatar(
                iconName: category?.iconName ?? 'category',
                colorValue: category?.colorValue ?? 0xFF90A4AE,
                size: 52,
                iconSize: 26,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.title,
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category?.name ?? 'Uncategorised',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            isIncome
                ? '+${Money.format(transaction.amountMinor)}'
                : '−${Money.format(transaction.amountMinor)}',
            style: theme.textTheme.displayMedium?.copyWith(
              color: isIncome ? AppColors.income : null,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          _DetailRow(label: 'Date', value: AppDate.fullDayLabel(date)),
          _DetailRow(label: 'Time', value: AppDate.timeLabel(date)),
          _DetailRow(label: 'Type', value: transaction.type.label),
          _DetailRow(label: 'Payment', value: transaction.paymentMethod.label),
          if (transaction.merchantName != null)
            _DetailRow(label: 'Merchant', value: transaction.merchantName!),
          if (transaction.description != null)
            _DetailRow(label: 'Description', value: transaction.description!),
          if (transaction.notes != null)
            _DetailRow(label: 'Notes', value: transaction.notes!),
          _DetailRow(
            label: 'Source',
            value: transaction.source.label,
          ),
          if (transaction.isConfirmed == false)
            _DetailRow(label: 'Status', value: 'Awaiting review'),
          if (transaction.categoryId == null) ...[
            const SizedBox(height: AppSpacing.xl),
            OutlinedButton.icon(
              onPressed: () => _assignCategory(context, ref),
              icon: const Icon(Icons.category_outlined),
              label: const Text('Assign a category'),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _delete(context, ref),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.expense,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _edit(context),
                  icon: const Icon(Icons.edit_rounded),
                  label: const Text('Edit'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
