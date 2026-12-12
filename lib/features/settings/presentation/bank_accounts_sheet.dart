import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/money.dart';
import '../data/preferences_repository.dart';
import '../domain/bank_account.dart';
import '../viewmodels/settings_viewmodel.dart';

/// Bottom sheet that lists the configured bank accounts (name + balance)
/// and allows adding or removing them.
class BankAccountsSheet extends ConsumerStatefulWidget {
  const BankAccountsSheet({super.key});

  @override
  ConsumerState<BankAccountsSheet> createState() => _BankAccountsSheetState();
}

class _BankAccountsSheetState extends ConsumerState<BankAccountsSheet> {
  Future<void> _add(BuildContext context) async {
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add bank account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'e.g. Federal',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: amountController,
              decoration: const InputDecoration(
                labelText: 'Current balance',
                hintText: 'e.g. 12500.00',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    final amount = Money.parse(amountController.text);
    if (amount == null || amount <= 0) return;
    final prefs = ref.read(preferencesControllerProvider).value ??
        AppPreferences.defaults;
    final accounts = [...prefs.bankAccounts, BankAccount(
      id: const Uuid().v4(),
      name: name,
      balanceMinor: amount,
    )];
    await ref.read(preferencesControllerProvider.notifier).setBankAccounts(accounts);
  }

  Future<void> _remove(BuildContext context, BankAccount account) async {
    final prefs = ref.read(preferencesControllerProvider).value ??
        AppPreferences.defaults;
    final accounts =
        prefs.bankAccounts.where((a) => a.id != account.id).toList();
    await ref.read(preferencesControllerProvider.notifier).setBankAccounts(accounts);
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(preferencesControllerProvider).value ??
        AppPreferences.defaults;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (prefs.bankAccounts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
              child: Text('No bank accounts yet.'),
            )
          else
            for (final account in prefs.bankAccounts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.account_balance_outlined),
                title: Text(account.name),
                subtitle: Text(Money.format(account.balanceMinor)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _remove(context, account),
                ),
              ),
          const SizedBox(height: AppSpacing.md),
          FilledButton.icon(
            onPressed: () => _add(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add bank'),
          ),
        ],
      ),
    );
  }
}
