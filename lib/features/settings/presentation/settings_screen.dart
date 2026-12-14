import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/domain/enums.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/security/pin_validator.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_card.dart';
import '../../categories/presentation/categories_screen.dart';
import '../../sms/presentation/merchant_rules_screen.dart';
import '../../sms/presentation/sms_import_sheet.dart';
import '../../sms/presentation/sms_permission_screen.dart';
import '../../sms/presentation/transaction_review_screen.dart';
import './bank_accounts_sheet.dart';
import '../../sms/viewmodels/sms_controller.dart';
import '../data/preferences_repository.dart';
import '../viewmodels/app_lock_controller.dart';
import '../viewmodels/settings_viewmodel.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _changeAppLock(
    BuildContext context,
    WidgetRef ref,
    bool enable,
  ) async {
    final controller = ref.read(appLockControllerProvider);
    if (!enable) {
      final pin = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Turn off privacy lock?'),
          content: TextField(
            controller: pin,
            autofocus: true,
            obscureText: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Current PIN'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Turn off'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        final valid = await controller.verify(pin.text);
        if (valid) {
          await controller.disable();
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Incorrect PIN.')),
          );
        }
      }
      return;
    }

    final pin = TextEditingController();
    final confirm = TextEditingController();
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Set a privacy lock'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'A 4–8 digit PIN stored in the Android keystore. '
                'Financial data stays hidden until it is entered.',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: pin,
                autofocus: true,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: confirm,
                obscureText: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Confirm PIN'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(dialogContext).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(AppStrings.cancel),
            ),
            FilledButton(
              onPressed: () {
                final validation = PinValidator.error(pin.text);
                if (validation != null) {
                  setState(() => error = validation);
                  return;
                }
                if (pin.text != confirm.text) {
                  setState(() => error = 'PINs do not match');
                  return;
                }
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (saved == true) await controller.enable(pin.text);
  }

  Future<void> _changeBackfillDays(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    var value = current;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'SMS backfill window (days)',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Slider(
                    min: 7,
                    max: 365,
                    divisions: 1,
                    value: value.clamp(7, 365).toDouble(),
                    label: '$value days',
                    onChanged: (newValue) =>
                        setState(() => value = newValue.round()),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: () {
                      ref
                          .read(preferencesControllerProvider.notifier)
                          .setSmsBackfillDays(value);
                      Navigator.pop(sheetContext);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final prefsAsync = ref.watch(preferencesControllerProvider);
    final prefs = prefsAsync.value ?? AppPreferences.defaults;
    final stats = ref.watch(databaseStatsProvider);
    final pendingReview = ref.watch(pendingReviewCountProvider).value ?? 0;
    final lockEnabled = ref.watch(appLockEnabledProvider).value ?? false;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(AppStrings.settings, style: theme.textTheme.displayMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppStrings.tagline,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(AppStrings.appearance, style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  for (final mode in AppThemeMode.values)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        mode == AppThemeMode.dark
                            ? Icons.dark_mode_rounded
                            : mode == AppThemeMode.light
                                ? Icons.light_mode_rounded
                                : Icons.brightness_auto_rounded,
                        color: prefs.themeMode == mode
                            ? theme.colorScheme.primary
                            : null,
                      ),
                      title: Text(mode.label),
                      trailing: prefs.themeMode == mode
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: theme.colorScheme.primary,
                              size: 20,
                            )
                          : null,
                      onTap: () => ref
                          .read(preferencesControllerProvider.notifier)
                          .setThemeMode(mode),
                    ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: AppCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.category_rounded,
                  color: theme.colorScheme.primary,
                ),
                title: Text(
                  'Manage categories',
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: const Text('Create, edit and reorganise categories'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CategoriesScreen(),
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.rule_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'Merchant rules',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: const Text('Suggestions and learned mappings'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MerchantRulesScreen(),
                      ),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.auto_awesome_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'Review detected transactions',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      pendingReview == 0
                          ? 'Nothing waiting for review'
                          : '$pendingReview waiting for review',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TransactionReviewScreen(),
                      ),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.sms_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'Import an SMS',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: const Text('No Android permission required'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const SmsImportSheet(),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.account_balance_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'Bank accounts',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      '${prefs.bankAccounts.length} configured',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const BankAccountsSheet(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Notifications', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  _SwitchRow(
                    title: 'Budget warnings',
                    subtitle: 'At 75%, 90% and over the limit',
                    value: prefs.notifyBudgetWarnings,
                    onChanged: (value) async {
                      if (value) {
                        await ref
                            .read(notificationServiceProvider)
                            .requestPermission();
                      }
                      await ref
                          .read(preferencesControllerProvider.notifier)
                          .setBudgetAlerts(value);
                    },
                  ),
                  _SwitchRow(
                    title: 'Detected transactions',
                    subtitle: 'When an SMS expense needs review',
                    value: prefs.notifyDetectedTransactions,
                    onChanged: (value) async {
                      if (value) {
                        await ref
                            .read(notificationServiceProvider)
                            .requestPermission();
                      }
                      await ref
                          .read(preferencesControllerProvider.notifier)
                          .setDetectedAlerts(value);
                    },
                  ),
                  _SwitchRow(
                    title: 'Monthly summary',
                    subtitle: 'A quick recap of your month',
                    value: prefs.notifyMonthlySummary,
                    onChanged: (value) async {
                      if (value) {
                        await ref
                            .read(notificationServiceProvider)
                            .requestPermission();
                      }
                      await ref
                          .read(preferencesControllerProvider.notifier)
                          .setMonthlySummary(value);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        AppIcons.fromName('shield'),
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(AppStrings.privacy,
                          style: theme.textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Vaultly works offline. Your transactions never leave this '
                    'device. SMS detection is opt-in and stores only a hash and '
                    'the extracted transaction fields — never the message text.',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _SwitchRow(
                    title: AppStrings.smsTracking,
                    subtitle: 'Requires an explicit Android permission prompt',
                    value: prefs.smsTrackingEnabled,
                    onChanged: (value) async {
                      if (!value) {
                        await ref.read(smsControllerProvider).stopObserving();
                        await ref
                            .read(preferencesControllerProvider.notifier)
                            .setSmsTracking(false);
                        return;
                      }
                      final granted =
                          await ref.read(smsPermissionProvider.future);
                      if (granted) {
                        await ref
                            .read(preferencesControllerProvider.notifier)
                            .setSmsTracking(true);
                        await ref.read(smsControllerProvider).scanRecent();
                        return;
                      }
                      // Explain before asking the OS for a sensitive permission.
                      if (context.mounted) {
                        await Navigator.of(context).push<bool>(
                          MaterialPageRoute<bool>(
                            builder: (_) => const SmsPermissionScreen(),
                          ),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.history_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'SMS backfill window',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: Text(
                      'Re-import SMS from the last ${prefs.smsBackfillDays} days',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _changeBackfillDays(context, ref, prefs.smsBackfillDays),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ref
                          .read(preferencesControllerProvider.notifier)
                          .clearDetectedSmsData();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Detected-SMS data cleared.'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const Text(AppStrings.clearSmsData),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              0,
            ),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Icon(
                      Icons.lock_outline_rounded,
                      color: theme.colorScheme.primary,
                    ),
                    title: Text(
                      'Privacy lock',
                      style: theme.textTheme.titleMedium,
                    ),
                    subtitle: const Text('Require a PIN to open Vaultly'),
                    value: lockEnabled,
                    onChanged: (value) =>
                        _changeAppLock(context, ref, value),
                  ),
                  Text(
                    'The PIN is stored in the Android keystore, not in the app database.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Your data', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  stats.when(
                    data: (map) => Column(
                      children: [
                        _StatRow(label: 'Transactions', value: '${map['transactions'] ?? 0}'),
                        _StatRow(label: 'Categories', value: '${map['categories'] ?? 0}'),
                        _StatRow(label: 'Budgets this month', value: '${map['budgets'] ?? 0}'),
                      ],
                    ),
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (_, __) => const Text('Could not load statistics.'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Vaultly 1.0.0  ·  Offline by design\nMade by Salman',
                    style: theme.textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      value: value,
      onChanged: onChanged,
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            value,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
