import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../settings/viewmodels/settings_viewmodel.dart';
import '../viewmodels/sms_controller.dart';
import 'sms_import_sheet.dart';

class SmsPermissionScreen extends ConsumerStatefulWidget {
  const SmsPermissionScreen({super.key});

  @override
  ConsumerState<SmsPermissionScreen> createState() =>
      _SmsPermissionScreenState();
}

class _SmsPermissionScreenState extends ConsumerState<SmsPermissionScreen> {
  bool _requesting = false;

  Future<void> _enable() async {
    setState(() => _requesting = true);
    final granted = await ref.read(smsControllerProvider).requestPermission();
    if (!mounted) return;
    setState(() => _requesting = false);
    if (granted) {
      await ref
          .read(preferencesControllerProvider.notifier)
          .setSmsTracking(true);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Permission was not granted. You can still add expenses manually '
            'or import an SMS.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final supported = ref.watch(smsControllerProvider).isSupported;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
              ),
              const Spacer(),
              Icon(
                Icons.sms_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Let Vaultly read transaction SMS',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'This is optional. With your permission, Vaultly reads eligible '
                'bank and UPI messages so you do not have to type every expense.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xl),
              _Bullet(
                icon: Icons.check_circle_outline_rounded,
                color: theme.colorScheme.primary,
                text: 'Only incoming transaction messages are considered.',
              ),
              _Bullet(
                icon: Icons.check_circle_outline_rounded,
                color: theme.colorScheme.primary,
                text: 'OTP, promotional and balance alerts are ignored.',
              ),
              _Bullet(
                icon: Icons.check_circle_outline_rounded,
                color: theme.colorScheme.primary,
                text: 'Message text is never stored — only a hash and the '
                    'extracted amount, merchant and reference.',
              ),
              _Bullet(
                icon: Icons.check_circle_outline_rounded,
                color: theme.colorScheme.primary,
                text: 'Nothing is uploaded. There is no backend.',
              ),
              _Bullet(
                icon: Icons.open_in_new_rounded,
                color: theme.colorScheme.tertiary,
                text: 'Android restricts SMS access. Google Play requires '
                    'approval for financial SMS apps; permission may be '
                    'unavailable on some devices.',
              ),
              const Spacer(),
              if (!supported)
                const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    'SMS detection is only available on Android. Use manual '
                    'entry or SMS import instead.',
                  ),
                ),
              FilledButton(
                onPressed: supported && !_requesting ? _enable : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: _requesting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Enable and scan recent SMS'),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  builder: (_) => const SmsImportSheet(),
                ),
                child: const Text('Import an SMS instead'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Not now'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
