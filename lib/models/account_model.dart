import 'package:flutter/material.dart';

enum AccountKind {
  cash,
  bank,
  creditCard;

  String get label => switch (this) {
        AccountKind.cash => 'Nakit',
        AccountKind.bank => 'Banka Hesabı',
        AccountKind.creditCard => 'Kredi Kartı',
      };

  String get storageKey => switch (this) {
        AccountKind.cash => 'cash',
        AccountKind.bank => 'bank',
        AccountKind.creditCard => 'credit_card',
      };

  static AccountKind fromStorage(String? value) => switch (value) {
        'bank' => AccountKind.bank,
        'credit_card' => AccountKind.creditCard,
        _ => AccountKind.cash,
      };
}

const Map<String, IconData> accountIconRegistry = {
  'payments': Icons.payments_outlined,
  'account_balance': Icons.account_balance_outlined,
  'credit_card': Icons.credit_card_outlined,
  'account_balance_wallet': Icons.account_balance_wallet_outlined,
  'savings': Icons.savings_outlined,
  'smartphone': Icons.smartphone_outlined,
  'currency_lira': Icons.currency_lira,
  'store': Icons.storefront_outlined,
};

const List<Color> accountColorPalette = [
  Color(0xFF15803D),
  Color(0xFF2563EB),
  Color(0xFF7C3AED),
  Color(0xFF0D9488),
  Color(0xFFD97706),
  Color(0xFFDC2626),
  Color(0xFF4F46E5),
  Color(0xFF6E7B73),
];

class AccountModel {
  final String id;
  final String name;
  final AccountKind kind;
  final String iconKey;
  final int colorValue;
  final double initialBalance;
  final bool isDefault;
  final int sortOrder;

  const AccountModel({
    required this.id,
    required this.name,
    required this.kind,
    required this.iconKey,
    required this.colorValue,
    this.initialBalance = 0.0,
    this.isDefault = false,
    this.sortOrder = 0,
  });

  IconData get icon =>
      accountIconRegistry[iconKey] ?? Icons.account_balance_wallet_outlined;

  Color get color => Color(colorValue);

  bool get isProtectedFallback => id == defaultCashAccount.id;

  AccountModel copyWith({
    String? id,
    String? name,
    AccountKind? kind,
    String? iconKey,
    int? colorValue,
    double? initialBalance,
    bool? isDefault,
    int? sortOrder,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      initialBalance: initialBalance ?? this.initialBalance,
      isDefault: isDefault ?? this.isDefault,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'kind': kind.storageKey,
      'iconKey': iconKey,
      'colorValue': colorValue,
      'initialBalance': initialBalance,
      'isDefault': isDefault,
      'sortOrder': sortOrder,
    };
  }

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    final rawIconKey = json['iconKey'] as String?;
    final safeIconKey =
        rawIconKey != null && accountIconRegistry.containsKey(rawIconKey)
            ? rawIconKey
            : 'account_balance_wallet';
    return AccountModel(
      id: json['id'] as String,
      name: json['name'] as String,
      kind: AccountKind.fromStorage(json['kind'] as String?),
      iconKey: safeIconKey,
      colorValue: (json['colorValue'] as num).toInt(),
      initialBalance: (json['initialBalance'] as num?)?.toDouble() ?? 0.0,
      isDefault: json['isDefault'] as bool? ?? false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'kind': kind.storageKey,
      'icon_key': iconKey,
      'color_value': colorValue,
      'initial_balance': initialBalance,
      'is_default': isDefault ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  factory AccountModel.fromMap(Map<String, Object?> map) {
    final rawIconKey = map['icon_key'] as String?;
    final safeIconKey =
        rawIconKey != null && accountIconRegistry.containsKey(rawIconKey)
            ? rawIconKey
            : 'account_balance_wallet';
    return AccountModel(
      id: map['id']! as String,
      name: map['name']! as String,
      kind: AccountKind.fromStorage(map['kind'] as String?),
      iconKey: safeIconKey,
      colorValue: map['color_value']! as int,
      initialBalance: (map['initial_balance'] as num?)?.toDouble() ?? 0.0,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }
}

const AccountModel defaultCashAccount = AccountModel(
  id: 'acc_cash',
  name: 'Nakit',
  kind: AccountKind.cash,
  iconKey: 'payments',
  colorValue: 0xFF15803D,
  isDefault: true,
  sortOrder: 10,
);

const AccountModel defaultBankAccount = AccountModel(
  id: 'acc_bank',
  name: 'Banka Hesabı',
  kind: AccountKind.bank,
  iconKey: 'account_balance',
  colorValue: 0xFF2563EB,
  isDefault: true,
  sortOrder: 20,
);

const AccountModel defaultCardAccount = AccountModel(
  id: 'acc_card',
  name: 'Kredi Kartı',
  kind: AccountKind.creditCard,
  iconKey: 'credit_card',
  colorValue: 0xFF7C3AED,
  isDefault: true,
  sortOrder: 30,
);

const List<AccountModel> defaultAccounts = [
  defaultCashAccount,
  defaultBankAccount,
  defaultCardAccount,
];

AccountModel accountById(
  String id, {
  List<AccountModel> accounts = defaultAccounts,
}) {
  for (final account in accounts) {
    if (account.id == id) {
      return account;
    }
  }
  return defaultCashAccount;
}
