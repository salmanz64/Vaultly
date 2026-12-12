import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/daos/budgets_dao.dart';
import '../database/daos/categories_dao.dart';
import '../database/daos/merchant_mappings_dao.dart';
import '../database/daos/sms_records_dao.dart';
import '../database/daos/transactions_dao.dart';
import '../database/daos/user_preferences_dao.dart';
import '../../features/budgets/data/budgets_repository.dart';
import '../../features/categories/data/categories_repository.dart';
import '../../features/settings/data/preferences_repository.dart';
import '../../features/transactions/data/transactions_repository.dart';

/// Opening the database once per ProviderScope keeps a single SQLite
/// connection and lets every DAO observe the same table updates.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(driftDatabase(name: 'vaultly'));
  ref.onDispose(database.close);
  return database;
});

final categoriesDaoProvider =
    Provider<CategoriesDao>((ref) => ref.watch(appDatabaseProvider).categoriesDao);

final transactionsDaoProvider = Provider<TransactionsDao>(
  (ref) => ref.watch(appDatabaseProvider).transactionsDao,
);

final budgetsDaoProvider =
    Provider<BudgetsDao>((ref) => ref.watch(appDatabaseProvider).budgetsDao);

final merchantMappingsDaoProvider = Provider<MerchantMappingsDao>(
  (ref) => ref.watch(appDatabaseProvider).merchantMappingsDao,
);

final smsRecordsDaoProvider =
    Provider<SmsRecordsDao>((ref) => ref.watch(appDatabaseProvider).smsRecordsDao);

final userPreferencesDaoProvider = Provider<UserPreferencesDao>(
  (ref) => ref.watch(appDatabaseProvider).userPreferencesDao,
);

final categoriesRepositoryProvider = Provider<CategoriesRepository>(
  (ref) => CategoriesRepository(ref.watch(appDatabaseProvider)),
);

final transactionsRepositoryProvider = Provider<TransactionsRepository>(
  (ref) => TransactionsRepository(ref.watch(appDatabaseProvider)),
);

final budgetsRepositoryProvider = Provider<BudgetsRepository>(
  (ref) => BudgetsRepository(ref.watch(appDatabaseProvider)),
);

final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) => PreferencesRepository(ref.watch(appDatabaseProvider)),
);
