import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/domain/enums.dart';
import '../data/preferences_repository.dart';
import '../domain/bank_account.dart';

final preferencesControllerProvider =
    AsyncNotifierProvider<PreferencesController, AppPreferences>(
  PreferencesController.new,
);

class PreferencesController extends AsyncNotifier<AppPreferences> {
  @override
  Future<AppPreferences> build() =>
      ref.read(preferencesRepositoryProvider).load();

  Future<void> apply(AppPreferences Function(AppPreferences) change) async {
    final current = state.value ?? AppPreferences.defaults;
    final next = change(current);
    state = AsyncValue.data(next);
    await _persist(next);
  }

  Future<void> setThemeMode(AppThemeMode mode) =>
      apply((prefs) => prefs.copyWith(themeMode: mode));

  Future<void> setSmsTracking(bool enabled) =>
      apply((prefs) => prefs.copyWith(smsTrackingEnabled: enabled));

  Future<void> setSmsBackfillDays(int days) =>
      apply((prefs) => prefs.copyWith(smsBackfillDays: days));

  Future<void> setBankAccounts(List<BankAccount> accounts) =>
      apply((prefs) => prefs.copyWith(bankAccounts: accounts));

  Future<void> setBudgetAlerts(bool enabled) =>
      apply((prefs) => prefs.copyWith(notifyBudgetWarnings: enabled));

  Future<void> setDetectedAlerts(bool enabled) =>
      apply((prefs) => prefs.copyWith(notifyDetectedTransactions: enabled));

  Future<void> setMonthlySummary(bool enabled) =>
      apply((prefs) => prefs.copyWith(notifyMonthlySummary: enabled));

  Future<void> setHasSeenWelcome(bool value) =>
      apply((prefs) => prefs.copyWith(hasSeenWelcome: value));

  Future<void> _persist(AppPreferences prefs) async {
    final repo = ref.read(preferencesRepositoryProvider);
    await repo.setThemeMode(prefs.themeMode);
    await repo.setSmsTracking(prefs.smsTrackingEnabled);
    await repo.setSmsBackfillDays(prefs.smsBackfillDays);
    await repo.setBankAccounts(prefs.bankAccounts);
    await repo.setBudgetAlerts(prefs.notifyBudgetWarnings);
    await repo.setDetectedAlerts(prefs.notifyDetectedTransactions);
    await repo.setMonthlySummary(prefs.notifyMonthlySummary);
    await repo.setHasSeenWelcome(prefs.hasSeenWelcome);
  }

  /// Privacy control: removes all retained SMS-derived metadata.
  Future<void> clearDetectedSmsData() =>
      ref.read(smsRecordsDaoProvider).deleteAll();
}

final databaseStatsProvider = FutureProvider<Map<String, int>>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final transactions = await db.transactionsDao
      .countAll();
  final categories = await db.categoriesDao.count();
  final budgets = (await db.budgetsDao.forMonth(
          DateTime(DateTime.now().year, DateTime.now().month)))
      .length;
  return {
    'transactions': transactions,
    'categories': categories,
    'budgets': budgets,
  };
});
