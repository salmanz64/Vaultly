import 'package:drift/drift.dart';

import '../domain/enums.dart';

/// Drift type converters. Enums are stored as their lowerCamel `name` so the
/// database stays readable during debugging and schema migrations are simple.

class TransactionTypeConverter extends TypeConverter<TransactionType, String> {
  const TransactionTypeConverter();

  @override
  TransactionType fromSql(String fromDb) =>
      TransactionType.values.byName(fromDb);

  @override
  String toSql(TransactionType value) => value.name;
}

class PaymentMethodConverter extends TypeConverter<PaymentMethod, String> {
  const PaymentMethodConverter();

  @override
  PaymentMethod fromSql(String fromDb) =>
      PaymentMethod.values.byName(fromDb);

  @override
  String toSql(PaymentMethod value) => value.name;
}

class TransactionSourceConverter extends TypeConverter<TransactionSource, String> {
  const TransactionSourceConverter();

  @override
  TransactionSource fromSql(String fromDb) =>
      TransactionSource.values.byName(fromDb);

  @override
  String toSql(TransactionSource value) => value.name;
}

class SmsDirectionConverter extends TypeConverter<SmsDirection, String> {
  const SmsDirectionConverter();

  @override
  SmsDirection fromSql(String fromDb) => SmsDirection.values.byName(fromDb);

  @override
  String toSql(SmsDirection value) => value.name;
}

class SmsProcessingStatusConverter
    extends TypeConverter<SmsProcessingStatus, String> {
  const SmsProcessingStatusConverter();

  @override
  SmsProcessingStatus fromSql(String fromDb) =>
      SmsProcessingStatus.values.byName(fromDb);

  @override
  String toSql(SmsProcessingStatus value) => value.name;
}

class MerchantSourceConverter extends TypeConverter<MerchantSource, String> {
  const MerchantSourceConverter();

  @override
  MerchantSource fromSql(String fromDb) =>
      MerchantSource.values.byName(fromDb);

  @override
  String toSql(MerchantSource value) => value.name;
}
