import 'package:uuid/uuid.dart';

enum TransactionType { expense, income }

class TransactionModel {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final DateTime date;
  final TransactionType type;
  final String? note;
  final String? recurringRuleId;

  TransactionModel({
    String? id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.type,
    this.note,
    this.recurringRuleId,
  }) : id = id ?? const Uuid().v4();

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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'categoryId': categoryId,
      'date': date.toIso8601String(),
      'type': type == TransactionType.income ? 'income' : 'expense',
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      if (recurringRuleId != null) 'recurringRuleId': recurringRuleId,
    };
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final rawNote = json['note'] as String?;
    final cleanedNote =
        rawNote != null && rawNote.trim().isNotEmpty ? rawNote.trim() : null;
    return TransactionModel(
      id: json['id'] as String?,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      categoryId: json['categoryId'] as String,
      date: DateTime.parse(json['date'] as String),
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      note: cleanedNote,
      recurringRuleId: json['recurringRuleId'] as String?,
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
      'type': type == TransactionType.income ? 'income' : 'expense',
      'note': cleanedNote,
      'recurring_rule_id': recurringRuleId,
    };
  }

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    final rawNote = map['note'] as String?;
    final cleanedNote =
        rawNote != null && rawNote.trim().isNotEmpty ? rawNote.trim() : null;
    return TransactionModel(
      id: map['id']! as String,
      title: map['title']! as String,
      amount: (map['amount']! as num).toDouble(),
      categoryId: map['category_id']! as String,
      date: DateTime.parse(map['date']! as String),
      type: map['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      note: cleanedNote,
      recurringRuleId: map['recurring_rule_id'] as String?,
    );
  }
}
