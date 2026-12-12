import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/user_preferences.dart';

part 'user_preferences_dao.g.dart';

@DriftAccessor(tables: [UserPreferences])
class UserPreferencesDao extends DatabaseAccessor<AppDatabase>
    with _$UserPreferencesDaoMixin {
  UserPreferencesDao(super.db);

  /// Values are JSON-encoded so a single key can hold a string, bool, list,
  /// or map without changing the schema later.
  Future<T?> getValue<T>(String key, T Function(Object? raw) decoder) async {
    final row =
        await (select(userPreferences)..where((t) => t.key.equals(key)))
            .getSingleOrNull();
    if (row == null) return null;
    try {
      return decoder(jsonDecode(row.value));
    } catch (_) {
      return null;
    }
  }

  Future<void> setValue<T>(String key, T value) => into(userPreferences).insert(
        UserPreferencesCompanion(
          key: Value(key),
          value: Value(jsonEncode(value)),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
        mode: InsertMode.insertOrReplace,
      );

  Future<void> remove(String key) =>
      (delete(userPreferences)..where((t) => t.key.equals(key))).go();

  Stream<PreferenceRow?> watchKey(String key) =>
      (select(userPreferences)..where((t) => t.key.equals(key))).watch().map(
            (rows) => rows.isEmpty ? null : rows.first,
          );
}
