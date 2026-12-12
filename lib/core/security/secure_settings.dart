import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secrets are stored in the platform keystore, never in SQLite.
class SecureSettingsRepository {
  const SecureSettingsRepository(this._storage);

  final FlutterSecureStorage _storage;
  static const _pinKey = 'app_lock_pin';

  Future<String?> getPin() => _storage.read(key: _pinKey);

  Future<void> setPin(String pin) => _storage.write(key: _pinKey, value: pin);

  Future<void> clearPin() => _storage.delete(key: _pinKey);
}

final secureSettingsRepositoryProvider = Provider<SecureSettingsRepository>(
  (ref) => SecureSettingsRepository(const FlutterSecureStorage()),
);
