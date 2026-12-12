// Shared domain enums used across features and persistence.
//
// Keeping these in `core` avoids circular dependencies between features and
// guarantees a single source of truth for values persisted in SQLite.

enum TransactionType { expense, income }

enum PaymentMethod { upi, cash, card, bankTransfer, other }

enum TransactionSource { manual, sms, import }

enum SmsDirection { debit, credit, unknown }

enum SmsProcessingStatus { detected, imported, ignored, duplicate, failed }

enum MerchantSource { builtIn, learned, user }

enum AppThemeMode { system, light, dark }

extension TransactionTypeX on TransactionType {
  bool get isExpense => this == TransactionType.expense;
  bool get isIncome => this == TransactionType.income;
  String get label => isExpense ? 'Expense' : 'Income';
}

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.upi => 'UPI',
        PaymentMethod.cash => 'Cash',
        PaymentMethod.card => 'Card',
        PaymentMethod.bankTransfer => 'Bank Transfer',
        PaymentMethod.other => 'Other',
      };

  String get iconName => switch (this) {
        PaymentMethod.upi => 'upi',
        PaymentMethod.cash => 'cash',
        PaymentMethod.card => 'card',
        PaymentMethod.bankTransfer => 'bank',
        PaymentMethod.other => 'other',
      };
}

extension TransactionSourceX on TransactionSource {
  String get label => switch (this) {
        TransactionSource.manual => 'Manual',
        TransactionSource.sms => 'Detected from SMS',
        TransactionSource.import => 'Imported',
      };
}

extension SmsDirectionX on SmsDirection {
  bool get isDebit => this == SmsDirection.debit;
  bool get isCredit => this == SmsDirection.credit;
  String get label => switch (this) {
        SmsDirection.debit => 'Money sent',
        SmsDirection.credit => 'Money received',
        SmsDirection.unknown => 'Unknown',
      };
}

extension SmsProcessingStatusX on SmsProcessingStatus {
  String get label => switch (this) {
        SmsProcessingStatus.detected => 'Awaiting review',
        SmsProcessingStatus.imported => 'Imported',
        SmsProcessingStatus.ignored => 'Ignored',
        SmsProcessingStatus.duplicate => 'Duplicate',
        SmsProcessingStatus.failed => 'Unparsed',
      };
}

extension MerchantSourceX on MerchantSource {
  String get label => switch (this) {
        MerchantSource.builtIn => 'Built-in',
        MerchantSource.learned => 'Learned from you',
        MerchantSource.user => 'Custom',
      };
}

extension AppThemeModeX on AppThemeMode {
  String get label => switch (this) {
        AppThemeMode.system => 'System',
        AppThemeMode.light => 'Light',
        AppThemeMode.dark => 'Dark',
      };
}
