import 'package:drift/drift.dart';

import 'converters.dart';
import 'daos/budgets_dao.dart';
import 'daos/categories_dao.dart';
import 'daos/merchant_mappings_dao.dart';
import 'daos/sms_records_dao.dart';
import 'daos/transactions_dao.dart';
import 'daos/user_preferences_dao.dart';
import 'tables/budgets.dart';
import 'tables/categories.dart';
import 'tables/merchant_mappings.dart';
import 'tables/sms_records.dart';
import 'tables/transactions.dart';
import 'tables/user_preferences.dart';
import '../constants/default_categories.dart';
import '../domain/enums.dart';

part 'app_database.g.dart';

/// Single source of truth for all local data. Everything is stored on-device;
/// no network client exists in this codebase.
@DriftDatabase(
  tables: [
    Categories,
    Transactions,
    Budgets,
    MerchantMappings,
    SmsRecords,
    UserPreferences,
  ],
  daos: [
    CategoriesDao,
    TransactionsDao,
    BudgetsDao,
    MerchantMappingsDao,
    SmsRecordsDao,
    UserPreferencesDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await seedDefaults();
        },
        beforeOpen: (details) async {
          // Drift does not enable foreign keys by default on SQLite.
          await customStatement('PRAGMA foreign_keys = ON');
        },
        onUpgrade: (m, from, to) async {
          // Add explicit, ordered steps here as the schema evolves; never
          // destructively recreate tables.
          if (from < 2) {
            await m.addColumn(transactions, transactions.bankAccountId);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_txn_bank ON transactions(bank_account_id)',
            );
          }
        },
      );

  /// Seeds default categories and merchant rules only on a fresh install.
  /// Stable string IDs make this safe to extend in future versions.
  Future<void> seedDefaults() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await batch((b) {
      b.insertAll(
        categories,
        [
          for (final category in kDefaultCategories)
            CategoriesCompanion.insert(
              id: category.id,
              name: category.name,
              iconName: category.iconName,
              colorValue: category.colorValue,
              type: category.type,
              isDefault: const Value(true),
              createdAt: now,
              updatedAt: now,
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );

      b.insertAll(
        merchantMappings,
        [
          for (final entry in kDefaultMerchantMappings.entries)
            MerchantMappingsCompanion.insert(
              id: 'merchant_${entry.key.replaceAll(RegExp(r'[^a-z0-9]'), '_')}',
              merchantKey: entry.key,
              displayName: entry.key,
              categoryId: Value(entry.value),
              source: MerchantSource.builtIn,
              createdAt: now,
              updatedAt: now,
            ),
        ],
        mode: InsertMode.insertOrIgnore,
      );
    });
  }
}
