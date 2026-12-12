import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/features/settings/domain/bank_account.dart';

void main() {
  test('bank account survives JSON round trip', () {
    const account = BankAccount(
      id: 'bank-1',
      name: 'Federal',
      balanceMinor: 125000,
    );
    final restored = BankAccount.fromJson(account.toJson());
    expect(restored.id, 'bank-1');
    expect(restored.name, 'Federal');
    expect(restored.balanceMinor, 125000);
  });
}
