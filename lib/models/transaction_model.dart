import 'package:uuid/uuid.dart';
import 'account_model.dart';

enum TransactionType { expense, income, transfer }

class TransactionModel {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final DateTime date;
  final TransactionType type;
  final String? note;
  final String? recurringRuleId;
  final String accountId;
  final String? toAccountId;
  final String? installmentGroupId;
  final int? installmentIndex;
  final int? installmentTotal;

  TransactionModel({
    String? id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.type,
    this.note,
    this.recurringRuleId,
    String? accountId,
    this.toAccountId,
    this.installmentGroupId,
    this.installmentIndex,
    this.installmentTotal,
  })  : id = id ?? const Uuid().v4(),
        accountId = (accountId != null && accountId.isNotEmpty)
            ? accountId
            : defaultCashAccount.id;

  bool get isTransfer => type == TransactionType.transfer;

  bool get isInstallment =>
      installmentGroupId != null &&
      installmentIndex != null &&
      installmentTotal != null &&
      installmentTotal! > 1;

  static TransactionType _parseType(String? raw) => switch (raw) {
        'income' => TransactionType.income,
        'transfer' => TransactionType.transfer,
        _ => TransactionType.expense,
      };

  static String _typeToStorage(TransactionType type) => switch (type) {
        TransactionType.income => 'income',
        TransactionType.transfer => 'transfer',
        TransactionType.expense => 'expense',
      };

  TransactionModel copyWith({
    String? id,
    String? title,
    double? amount,
    String? categoryId,
    DateTime? date,
    TransactionType? type,
    String? note,
    bool clearNote = false,
    String? recurringRuleId,
    bool clearRecurringRuleId = false,
    String? accountId,
    String? toAccountId,
    bool clearToAccountId = false,
    String? installmentGroupId,
    bool clearInstallment = false,
    int? installmentIndex,
    int? installmentTotal,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      type: type ?? this.type,
      note: clearNote ? null : (note ?? this.note),
      recurringRuleId: clearRecurringRuleId
          ? null
          : (recurringRuleId ?? this.recurringRuleId),
      accountId: accountId ?? this.accountId,
      toAccountId:
          clearToAccountId ? null : (toAccountId ?? this.toAccountId),
      installmentGroupId: clearInstallment
          ? null
          : (installmentGroupId ?? this.installmentGroupId),
      installmentIndex:
          clearInstallment ? null : (installmentIndex ?? this.installmentIndex),
      installmentTotal:
          clearInstallment ? null : (installmentTotal ?? this.installmentTotal),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'categoryId': categoryId,
      'date': date.toIso8601String(),
      'type': _typeToStorage(type),
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      if (recurringRuleId != null) 'recurringRuleId': recurringRuleId,
      'accountId': accountId,
      if (toAccountId != null) 'toAccountId': toAccountId,
      if (installmentGroupId != null) 'installmentGroupId': installmentGroupId,
      if (installmentIndex != null) 'installmentIndex': installmentIndex,
      if (installmentTotal != null) 'installmentTotal': installmentTotal,
    };
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final rawNote = json['note'] as String?;
    final cleanedNote =
        rawNote != null && rawNote.trim().isNotEmpty ? rawNote.trim() : null;
    final rawAccountId = json['accountId'] as String?;
    return TransactionModel(
      id: json['id'] as String?,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      categoryId: json['categoryId'] as String,
      date: DateTime.parse(json['date'] as String),
      type: _parseType(json['type'] as String?),
      note: cleanedNote,
      recurringRuleId: json['recurringRuleId'] as String?,
      accountId: (rawAccountId != null && rawAccountId.isNotEmpty)
          ? rawAccountId
          : defaultCashAccount.id,
      toAccountId: json['toAccountId'] as String?,
      installmentGroupId: json['installmentGroupId'] as String?,
      installmentIndex: (json['installmentIndex'] as num?)?.toInt(),
      installmentTotal: (json['installmentTotal'] as num?)?.toInt(),
    );
  }

  Map<String, Object?> toMap() {
    final cleanedNote =
        note != null && note!.trim().isNotEmpty ? note!.trim() : null;
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category_id': categoryId,
      'date': date.toIso8601String(),
      'type': _typeToStorage(type),
      'note': cleanedNote,
      'recurring_rule_id': recurringRuleId,
      'account_id': accountId,
      'to_account_id': toAccountId,
      'installment_group_id': installmentGroupId,
      'installment_index': installmentIndex,
      'installment_total': installmentTotal,
    };
  }

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    final rawNote = map['note'] as String?;
    final cleanedNote =
        rawNote != null && rawNote.trim().isNotEmpty ? rawNote.trim() : null;
    final rawAccountId = map['account_id'] as String?;
    return TransactionModel(
      id: map['id']! as String,
      title: map['title']! as String,
      amount: (map['amount']! as num).toDouble(),
      categoryId: map['category_id']! as String,
      date: DateTime.parse(map['date']! as String),
      type: _parseType(map['type'] as String?),
      note: cleanedNote,
      recurringRuleId: map['recurring_rule_id'] as String?,
      accountId: (rawAccountId != null && rawAccountId.isNotEmpty)
          ? rawAccountId
          : defaultCashAccount.id,
      toAccountId: map['to_account_id'] as String?,
      installmentGroupId: map['installment_group_id'] as String?,
      installmentIndex: map['installment_index'] as int?,
      installmentTotal: map['installment_total'] as int?,
    );
  }
}
