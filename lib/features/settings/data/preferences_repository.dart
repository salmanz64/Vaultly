import '../../../core/database/app_database.dart';
import '../../../core/database/daos/user_preferences_dao.dart';
import '../../../core/domain/enums.dart';
import '../domain/bank_account.dart';

/// Typed facade over the generic key/value table.
class AppPreferences {
  const AppPreferences({
    required this.themeMode,
    required this.smsTrackingEnabled,
    required this.smsBackfillDays,
    required this.bankAccounts,
    required this.notifyBudgetWarnings,
    required this.notifyDetectedTransactions,
    required this.notifyMonthlySummary,
    required this.hasSeenWelcome,
  });

  final AppThemeMode themeMode;
  final bool smsTrackingEnabled;
  final int smsBackfillDays;
  final List<BankAccount> bankAccounts;
  final bool notifyBudgetWarnings;
  final bool notifyDetectedTransactions;
  final bool notifyMonthlySummary;
  final bool hasSeenWelcome;

  static const defaults = AppPreferences(
    themeMode: AppThemeMode.system,
    smsTrackingEnabled: false,
    smsBackfillDays: 90,
    bankAccounts: [],
    notifyBudgetWarnings: true,
    notifyDetectedTransactions: true,
    notifyMonthlySummary: true,
    hasSeenWelcome: false,
  );

  AppPreferences copyWith({
    AppThemeMode? themeMode,
    bool? smsTrackingEnabled,
    int? smsBackfillDays,
    List<BankAccount>? bankAccounts,
    bool? notifyBudgetWarnings,
    bool? notifyDetectedTransactions,
    bool? notifyMonthlySummary,
    bool? hasSeenWelcome,
  }) =>
      AppPreferences(
        themeMode: themeMode ?? this.themeMode,
        smsTrackingEnabled: smsTrackingEnabled ?? this.smsTrackingEnabled,
        smsBackfillDays: smsBackfillDays ?? this.smsBackfillDays,
        bankAccounts: bankAccounts ?? this.bankAccounts,
        notifyBudgetWarnings: notifyBudgetWarnings ?? this.notifyBudgetWarnings,
        notifyDetectedTransactions:
            notifyDetectedTransactions ?? this.notifyDetectedTransactions,
        notifyMonthlySummary: notifyMonthlySummary ?? this.notifyMonthlySummary,
        hasSeenWelcome: hasSeenWelcome ?? this.hasSeenWelcome,
      );
}

class PreferencesRepository {
  PreferencesRepository(this._db);

  final AppDatabase _db;
  UserPreferencesDao get _dao => _db.userPreferencesDao;

  static const _kTheme = 'theme_mode';
  static const _kSms = 'sms_tracking_enabled';
  static const _kSmsBackfillDays = 'sms_backfill_days';
  static const _kBankAccounts = 'bank_accounts';
  static const _kBudgetAlerts = 'notify_budget_warnings';
  static const _kDetectedAlerts = 'notify_detected_transactions';
  static const _kMonthlySummary = 'notify_monthly_summary';
  static const _kSeenWelcome = 'has_seen_welcome';

  Future<AppPreferences> load() async {
    final themeName = await _dao.getValue<String?>(
      _kTheme,
      (raw) => raw as String?,
    );
    final themeMode = AppThemeMode.values.firstWhere(
      (mode) => mode.name == themeName,
      orElse: () => AppPreferences.defaults.themeMode,
    );
    return AppPreferences(
      themeMode: themeMode,
      smsTrackingEnabled: await _bool(_kSms, false),
      smsBackfillDays: await _int(_kSmsBackfillDays, AppPreferences.defaults.smsBackfillDays),
      bankAccounts: await _bankAccounts(),
      notifyBudgetWarnings: await _bool(_kBudgetAlerts, true),
      notifyDetectedTransactions: await _bool(_kDetectedAlerts, true),
      notifyMonthlySummary: await _bool(_kMonthlySummary, true),
      hasSeenWelcome: await _bool(_kSeenWelcome, false),
    );
  }

  /// Generic access used by feature-level controllers (e.g. budget alert
  /// deduplication) without exposing the raw DAO.
  Future<T?> getValue<T>(String key, T Function(Object? raw) decoder) =>
      _dao.getValue<T>(key, decoder);

  Future<void> setValue<T>(String key, T value) =>
      _dao.setValue<T>(key, value);

  Future<bool> _bool(String key, bool fallback) async =>
      await _dao.getValue<bool?>(key, (raw) => raw as bool?) ?? fallback;

  Future<void> setThemeMode(AppThemeMode mode) =>
      _dao.setValue<String>(_kTheme, mode.name);

  Future<void> setSmsTracking(bool enabled) =>
      _dao.setValue<bool>(_kSms, enabled);

  Future<int> _int(String key, int fallback) async =>
      await _dao.getValue<int?>(key, (raw) => raw as int?) ?? fallback;

  Future<List<BankAccount>> _bankAccounts() async {
    final raw = await _dao.getValue<List<dynamic>?>(
      _kBankAccounts,
      (value) => value is List ? value : null,
    );
    if (raw == null) return const [];
    return raw
        .whereType<Map>()
        .map((map) => BankAccount.fromJson(Map<String, dynamic>.from(map)))
        .toList();
  }

  Future<void> setBankAccounts(List<BankAccount> accounts) =>
      _dao.setValue<List<Map<String, dynamic>>>(_kBankAccounts, accounts.map((a) => a.toJson()).toList());

  Future<void> setSmsBackfillDays(int days) =>
      _dao.setValue<int>(_kSmsBackfillDays, days);

  Future<void> setBudgetAlerts(bool enabled) =>
      _dao.setValue<bool>(_kBudgetAlerts, enabled);

  Future<void> setDetectedAlerts(bool enabled) =>
      _dao.setValue<bool>(_kDetectedAlerts, enabled);

  Future<void> setMonthlySummary(bool enabled) =>
      _dao.setValue<bool>(_kMonthlySummary, enabled);

  Future<void> setHasSeenWelcome(bool value) =>
      _dao.setValue<bool>(_kSeenWelcome, value);
}
