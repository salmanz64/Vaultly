import 'package:drift/drift.dart';

/// Simple key/value store for non-secret preferences. Secrets (e.g. a future
/// cloud token) belong in flutter_secure_storage, never here.
@DataClassName('PreferenceRow')
class UserPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {key};
}
