/// A bank account the user has set up (e.g. Federal, ICIC) with its
/// current balance in minor units (paise).
class BankAccount {
  const BankAccount({
    required this.id,
    required this.name,
    required this.balanceMinor,
  });

  final String id;
  final String name;
  final int balanceMinor;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'balanceMinor': balanceMinor,
      };

  factory BankAccount.fromJson(Map<String, dynamic> json) => BankAccount(
        id: json['id'] as String,
        name: json['name'] as String,
        balanceMinor: (json['balanceMinor'] as num).toInt(),
      );
}
