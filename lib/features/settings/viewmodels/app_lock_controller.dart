import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/secure_settings.dart';

final appLockEnabledProvider = FutureProvider<bool>((ref) async {
  final pin = await ref.watch(secureSettingsRepositoryProvider).getPin();
  return pin != null;
});

final appUnlockedProvider =
    NotifierProvider<AppUnlockedNotifier, bool>(AppUnlockedNotifier.new);

class AppUnlockedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void unlock() => state = true;

  void lock() => state = false;
}

final appLockControllerProvider = Provider<AppLockController>(
  (ref) => AppLockController(ref),
);

class AppLockController {
  AppLockController(this._ref);

  final Ref _ref;

  Future<bool> verify(String pin) async {
    final stored = await _ref.read(secureSettingsRepositoryProvider).getPin();
    if (stored == null) return true;
    return stored == pin;
  }

  Future<void> enable(String pin) async {
    await _ref.read(secureSettingsRepositoryProvider).setPin(pin);
    _ref.invalidate(appLockEnabledProvider);
  }

  Future<void> disable() async {
    await _ref.read(secureSettingsRepositoryProvider).clearPin();
    _ref.invalidate(appLockEnabledProvider);
  }

  void unlock() => _ref.read(appUnlockedProvider.notifier).unlock();

  void lock() => _ref.read(appUnlockedProvider.notifier).lock();
}
