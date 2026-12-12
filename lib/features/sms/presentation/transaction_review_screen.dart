import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/enums.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/app_date.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/category_avatar.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../../transactions/presentation/add_transaction_sheet.dart';
import '../domain/merchant_categorizer.dart';
import '../viewmodels/sms_controller.dart';

class TransactionReviewScreen extends ConsumerWidget {
  const TransactionReviewScreen({super.key});

  Future<String?> _pickCategory(
    BuildContext context,
    WidgetRef ref,
    TransactionRow row,
  ) async {
    final categories = ref.read(categoriesProvider).value ?? const [];
    final choices = categories
        .where((c) => c.type == row.type && !c.isArchived)
        .toList();
    return showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Choose a category',
              style: Theme.of(sheetContext).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(child: Icon(Icons.help_outline)),
                    title: const Text('Uncategorised'),
                    onTap: () => Navigator.pop(sheetContext, null),
                  ),
                  for (final category in choices)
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
    );
  }

  Future<void> _confirm(
    BuildContext context,
    WidgetRef ref,
    TransactionRow row,
    CategorySuggestion suggestion,
  ) async {
    String? categoryId;
    final suggestedId = suggestion.categoryId;
    if (suggestion.isCertain && suggestedId != null) {
      final categories = ref.read(categoriesProvider).value ?? const [];
      final suggested =
          categories.where((c) => c.id == suggestedId).firstOrNull;
      // Only trust the suggestion if it matches the transaction type.
      categoryId = suggested != null && suggested.type == row.type
          ? suggestedId
          : null;
    }
    categoryId =
        categoryId ?? await _pickCategory(context, ref, row);
    await ref
        .read(smsRepositoryProvider)
        .markConfirmed(row.id, categoryId);
    if (categoryId != null && row.merchantName != null) {
      await ref
          .read(merchantRulesRepositoryProvider)
          .learn(row.merchantName!, categoryId);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction added to your records.')),
      );
    }
  }

  Future<void> _ignore(
    BuildContext context,
    WidgetRef ref,
    TransactionRow row,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ignore this transaction?'),
        content: const Text(
          'It will be hidden from your records. You can clear detected-SMS '
          'data from Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ignore'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(smsRepositoryProvider).markIgnored(row.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pendingAsync = ref.watch(pendingTransactionsProvider);
    final rows = pendingAsync.value ?? const <TransactionRow>[];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final categoryLookup = {for (final c in categories) c.id: c};
    final mappingsAsync = ref.watch(smsMappingsProvider);
    final mappings = mappingsAsync.value ?? const [];
    final categorizer = ref.watch(merchantCategorizerProvider);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton.filledTonal(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Review detected',
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                        if (rows.isNotEmpty)
                          CircleAvatar(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              '${rows.length}',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'These transactions were found in eligible bank SMS. '
                      'Nothing is added to your records until you confirm.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            if (pendingAsync.isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (rows.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  iconName: 'verified',
                  title: 'All caught up',
                  message: 'No transactions are waiting for review.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final row = rows[index];
                      final suggestion =
                          categorizer.suggest(row.merchantName, mappings);
                      final category = categoryLookup[suggestion.categoryId];
                      // Show the confidence of the suggestion that actually
                      // drives the Confirm decision (fall back to the
                      // transaction's own confidence when there is none).
                      final confidence = suggestion.hasSuggestion
                          ? suggestion.confidence.clamp(0.0, 1.0)
                          : (row.confidence ?? 0);
                      final confidenceColor = confidence >= 0.85
                          ? AppColors.income
                          : confidence >= 0.6
                              ? AppColors.warning
                              : AppColors.expense;
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  CategoryAvatar(
                                    iconName: category?.iconName ?? 'sms',
                                    colorValue:
                                        category?.colorValue ?? 0xFF90A4AE,
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          row.merchantName ?? row.title,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${row.type.label} · '
                                          '${row.paymentMethod.label} · '
                                          '${AppDate.dayLabel(
                                            DateTime.fromMillisecondsSinceEpoch(
                                              row.transactionDate,
                                            ),
                                          )}',
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    Money.format(row.amountMinor),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: row.type.isIncome
                                          ? AppColors.income
                                          : null,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.md),
                              // Category row
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.category_rounded,
                                    size: 16,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      suggestion.hasSuggestion
                                          ? 'Category: ${category?.name ?? 'Unknown category'}'
                                          : 'Category: Uncategorised — choose a category',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              // Confidence row
                              Row(
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 16,
                                    color: confidenceColor,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    'Confidence',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: confidenceColor.withValues(
                                        alpha: 0.15,
                                      ),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '${(confidence * 100).round()}% confidence',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: confidenceColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              LinearProgressIndicator(
                                value: confidence.clamp(0.0, 1.0).toDouble(),
                                minHeight: 4,
                                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                                color: confidenceColor,
                              ),
                              if (row.referenceId != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    'Ref ${row.referenceId}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ),
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  TextButton(
                                    onPressed: () => _ignore(context, ref, row),
                                    child: const Text('Ignore'),
                                  ),
                                  TextButton(
                                    onPressed: () => showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      useSafeArea: true,
                                      builder: (_) => TransactionFormSheet(
                                        existing: row,
                                      ),
                                    ),
                                    child: const Text('Edit details'),
                                  ),
                                  const Spacer(),
                                  FilledButton(
                                    onPressed: () =>
                                        _confirm(context, ref, row, suggestion),
                                    child: const Text('Confirm'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: rows.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
