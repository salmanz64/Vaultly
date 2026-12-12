import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/domain/enums.dart';
import '../../../core/theme/app_spacing.dart';
import '../../home/viewmodels/home_viewmodel.dart';
import '../viewmodels/sms_controller.dart';
import 'merchant_rule_form_sheet.dart';

class MerchantRulesScreen extends ConsumerStatefulWidget {
  const MerchantRulesScreen({super.key});

  @override
  ConsumerState<MerchantRulesScreen> createState() =>
      _MerchantRulesScreenState();
}

class _MerchantRulesScreenState extends ConsumerState<MerchantRulesScreen> {
  void _openForm({MerchantMappingRow? existing}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => MerchantRuleFormSheet(existing: existing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rulesAsync = ref.watch(smsMappingsProvider);
    final rules = rulesAsync.value ?? const <MerchantMappingRow>[];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final categoryLookup = {for (final c in categories) c.id: c};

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
                            'Merchant rules',
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Vaultly suggests a category when a merchant matches a '
                      'rule. Rules you confirm are learned automatically and '
                      'take priority over built-in ones.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            if (rulesAsync.isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  96,
                ),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final rule = rules[index];
                      final category = categoryLookup[rule.categoryId];
                      return Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              rule.displayName.isNotEmpty
                                  ? rule.displayName[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          title: Text(rule.displayName),
                          subtitle: Text(
                            '${category?.name ?? 'No category'}  ·  '
                            '${rule.source.label}  ·  '
                            '${(rule.confidence * 100).round()}%  ·  '
                            '${rule.useCount} uses',
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (action) {
                              if (action == 'edit') {
                                _openForm(existing: rule);
                              } else {
                                ref
                                    .read(merchantRulesRepositoryProvider)
                                    .deleteRule(rule.id);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    childCount: rules.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New rule'),
      ),
    );
  }
}
