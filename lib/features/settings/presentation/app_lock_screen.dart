import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/security/pin_validator.dart';
import '../../../core/theme/app_spacing.dart';
import '../viewmodels/app_lock_controller.dart';

class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  final _pin = StringBuffer();
  String? _error;
  bool _busy = false;

  void _pressed(String digit) {
    if (_busy) return;
    setState(() {
      _error = null;
      if (_pin.length >= PinValidator.maxLength) return;
      _pin.write(digit);
    });
  }

  void _delete() {
    if (_busy || _pin.isEmpty) return;
    setState(() {
      final current = _pin.toString();
      _pin.clear();
      _pin.write(current.substring(0, current.length - 1));
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final entered = _pin.toString();
    final error = PinValidator.error(entered);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() => _busy = true);
    final ok = await ref.read(appLockControllerProvider).verify(entered);
    if (!mounted) return;
    if (ok) {
      ref.read(appLockControllerProvider).unlock();
    } else {
      setState(() {
        _pin.clear();
        _error = 'Incorrect PIN. Try again.';
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final length = _pin.length;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const Spacer(),
              Icon(
                Icons.lock_rounded,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppStrings.appName,
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Enter your PIN to continue',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < PinValidator.maxLength; i++)
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i < length
                            ? theme.colorScheme.primary
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 20,
                child: Text(
                  _error ?? '',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
              const Spacer(),
              for (final row in [
                ['1', '2', '3'],
                ['4', '5', '6'],
                ['7', '8', '9'],
                ['clear', '0', 'delete'],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final key in row)
                        SizedBox(
                          width: 72,
                          height: 56,
                          child: OutlinedButton(
                            onPressed: () {
                              if (key == 'clear') {
                                setState(() {
                                  _pin.clear();
                                  _error = null;
                                });
                              } else if (key == 'delete') {
                                _delete();
                              } else {
                                _pressed(key);
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              key == 'delete'
                                  ? '⌫'
                                  : key == 'clear'
                                      ? 'C'
                                      : key,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: Text('Unlock'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
