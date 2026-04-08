import 'package:uuid/uuid.dart';

enum TransactionType { expense, income }

class TransactionModel {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final DateTime date;
  final TransactionType type;
  final String currency; // 'TRY', 'USD', 'EUR', 'GBP'

  TransactionModel({
    String? id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.type,
    this.currency = 'TRY',
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'categoryId': categoryId,
      'date': date.toIso8601String(),
      'type': type == TransactionType.expense ? 'expense' : 'income',
      'currency': currency,
    };
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    return TransactionModel(
      id: json['id'],
      title: json['title'],
      amount: (json['amount'] as num).toDouble(),
      categoryId: json['categoryId'],
      date: DateTime.parse(json['date']),
      type: json['type'] == 'expense' ? TransactionType.expense : TransactionType.income,
      currency: json['currency'] ?? 'TRY', // Default for older data
    );
  }
}
