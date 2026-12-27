import 'package:uuid/uuid.dart';
import 'transaction_model.dart';

enum RecurringMode { auto, manual }

class RecurringRuleModel {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final TransactionType type;
  final String? note;
  final int dayOfMonth;
  final RecurringMode mode;
  final bool isActive;
  final String? lastAppliedYearMonth;
  final DateTime createdAt;

  RecurringRuleModel({
    String? id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.type,
    this.note,
    required int dayOfMonth,
    this.mode = RecurringMode.manual,
    this.isActive = true,
    this.lastAppliedYearMonth,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        dayOfMonth = dayOfMonth.clamp(1, 31),
        createdAt = createdAt ?? DateTime.now();

  DateTime scheduledDateForMonth(int year, int month) {
    final lastDayOfMonth = DateTime(year, month + 1, 0).day;
    final clampedDay = dayOfMonth.clamp(1, lastDayOfMonth);
    return DateTime(year, month, clampedDay);
  }

  RecurringRuleModel copyWith({
    String? id,
    String? title,
    double? amount,
    String? categoryId,
    TransactionType? type,
    String? note,
    bool clearNote = false,
    int? dayOfMonth,
    RecurringMode? mode,
    bool? isActive,
    String? lastAppliedYearMonth,
    bool clearLastAppliedYearMonth = false,
    DateTime? createdAt,
  }) {
    return RecurringRuleModel(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      note: clearNote ? null : (note ?? this.note),
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      mode: mode ?? this.mode,
      isActive: isActive ?? this.isActive,
      lastAppliedYearMonth: clearLastAppliedYearMonth
          ? null
          : (lastAppliedYearMonth ?? this.lastAppliedYearMonth),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'categoryId': categoryId,
      'type': type == TransactionType.income ? 'income' : 'expense',
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      'dayOfMonth': dayOfMonth,
      'mode': mode == RecurringMode.auto ? 'auto' : 'manual',
      'isActive': isActive,
      if (lastAppliedYearMonth != null)
        'lastAppliedYearMonth': lastAppliedYearMonth,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory RecurringRuleModel.fromJson(Map<String, dynamic> json) {
    final rawNote = json['note'] as String?;
    final cleanedNote =
        rawNote != null && rawNote.trim().isNotEmpty ? rawNote.trim() : null;
    return RecurringRuleModel(
      id: json['id'] as String?,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      categoryId: json['categoryId'] as String,
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      note: cleanedNote,
      dayOfMonth: (json['dayOfMonth'] as num).toInt(),
      mode: json['mode'] == 'auto' ? RecurringMode.auto : RecurringMode.manual,
      isActive: json['isActive'] as bool? ?? true,
      lastAppliedYearMonth: json['lastAppliedYearMonth'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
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
      'type': type == TransactionType.income ? 'income' : 'expense',
      'note': cleanedNote,
      'day_of_month': dayOfMonth,
      'mode': mode == RecurringMode.auto ? 'auto' : 'manual',
      'is_active': isActive ? 1 : 0,
      'last_applied_ym': lastAppliedYearMonth,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory RecurringRuleModel.fromMap(Map<String, Object?> map) {
    final rawNote = map['note'] as String?;
    final cleanedNote =
        rawNote != null && rawNote.trim().isNotEmpty ? rawNote.trim() : null;
    return RecurringRuleModel(
      id: map['id']! as String,
      title: map['title']! as String,
      amount: (map['amount']! as num).toDouble(),
      categoryId: map['category_id']! as String,
      type: map['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      note: cleanedNote,
      dayOfMonth: map['day_of_month']! as int,
      mode: map['mode'] == 'auto' ? RecurringMode.auto : RecurringMode.manual,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      lastAppliedYearMonth: map['last_applied_ym'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }
}
