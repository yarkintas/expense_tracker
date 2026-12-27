import 'package:uuid/uuid.dart';
import 'account_model.dart';
import 'transaction_model.dart';

enum RecurringMode { auto, manual }

enum RecurringFrequency {
  weekly,
  monthly,
  yearly;

  String get label => switch (this) {
        RecurringFrequency.weekly => 'Haftalık',
        RecurringFrequency.monthly => 'Aylık',
        RecurringFrequency.yearly => 'Yıllık',
      };

  String get storageKey => switch (this) {
        RecurringFrequency.weekly => 'weekly',
        RecurringFrequency.monthly => 'monthly',
        RecurringFrequency.yearly => 'yearly',
      };

  static RecurringFrequency fromStorage(String? value) => switch (value) {
        'weekly' => RecurringFrequency.weekly,
        'yearly' => RecurringFrequency.yearly,
        _ => RecurringFrequency.monthly,
      };
}

class RecurringRuleModel {
  static const int maxCatchUpOccurrences = 24;

  static const List<String> _weekdayNames = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  static const List<String> _monthNames = [
    'Ocak',
    'Şubat',
    'Mart',
    'Nisan',
    'Mayıs',
    'Haziran',
    'Temmuz',
    'Ağustos',
    'Eylül',
    'Ekim',
    'Kasım',
    'Aralık',
  ];

  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final TransactionType type;
  final String? note;
  final int dayOfMonth;
  final RecurringFrequency frequency;
  final int weekday;
  final int monthOfYear;
  final String accountId;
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
    int dayOfMonth = 1,
    this.frequency = RecurringFrequency.monthly,
    int weekday = 1,
    int monthOfYear = 1,
    String? accountId,
    this.mode = RecurringMode.manual,
    this.isActive = true,
    this.lastAppliedYearMonth,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        dayOfMonth = dayOfMonth.clamp(1, 31),
        weekday = weekday.clamp(1, 7),
        monthOfYear = monthOfYear.clamp(1, 12),
        accountId = (accountId != null && accountId.isNotEmpty)
            ? accountId
            : defaultBankAccount.id,
        createdAt = createdAt ?? DateTime.now();

  DateTime scheduledDateForMonth(int year, int month) {
    final lastDayOfMonth = DateTime(year, month + 1, 0).day;
    final clampedDay = dayOfMonth.clamp(1, lastDayOfMonth);
    return DateTime(year, month, clampedDay);
  }

  DateTime scheduledDateForPeriod(DateTime anchor) {
    final day = DateTime(anchor.year, anchor.month, anchor.day);
    return switch (frequency) {
      RecurringFrequency.weekly => day
          .subtract(Duration(days: day.weekday - 1))
          .add(Duration(days: weekday - 1)),
      RecurringFrequency.monthly => scheduledDateForMonth(day.year, day.month),
      RecurringFrequency.yearly => () {
          final lastDay = DateTime(day.year, monthOfYear + 1, 0).day;
          return DateTime(day.year, monthOfYear, dayOfMonth.clamp(1, lastDay));
        }(),
    };
  }

  String periodKeyForDate(DateTime date) {
    return switch (frequency) {
      RecurringFrequency.weekly => () {
          final normalized = DateTime(date.year, date.month, date.day);
          final monday =
              normalized.subtract(Duration(days: normalized.weekday - 1));
          return 'W-${monday.year}-${monday.month.toString().padLeft(2, '0')}-${monday.day.toString().padLeft(2, '0')}';
        }(),
      RecurringFrequency.monthly =>
        '${date.year}-${date.month.toString().padLeft(2, '0')}',
      RecurringFrequency.yearly => 'Y-${date.year}',
    };
  }

  DateTime? _parsePeriodStart(String raw) {
    final trimmed = raw.trim();
    if (frequency == RecurringFrequency.weekly) {
      final cleaned = trimmed.startsWith('W-') ? trimmed.substring(2) : trimmed;
      final parts = cleaned.split('-');
      if (parts.length == 3) {
        final y = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        final d = int.tryParse(parts[2]);
        if (y != null && m != null && d != null) {
          final date = DateTime(y, m, d);
          return date.subtract(Duration(days: date.weekday - 1));
        }
      }
      return null;
    }

    if (frequency == RecurringFrequency.yearly) {
      final cleaned = trimmed.startsWith('Y-') ? trimmed.substring(2) : trimmed;
      final y = int.tryParse(cleaned.split('-').first);
      if (y != null) {
        return DateTime(y, 1, 1);
      }
      return null;
    }

    final parts = trimmed.split('-');
    if (parts.length >= 2) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (y != null && m != null && m >= 1 && m <= 12) {
        return DateTime(y, m, 1);
      }
    }
    return null;
  }

  DateTime _periodStart(DateTime anchor) {
    final normalized = DateTime(anchor.year, anchor.month, anchor.day);
    return switch (frequency) {
      RecurringFrequency.weekly =>
        normalized.subtract(Duration(days: normalized.weekday - 1)),
      RecurringFrequency.monthly => DateTime(normalized.year, normalized.month),
      RecurringFrequency.yearly => DateTime(normalized.year),
    };
  }

  DateTime _nextPeriodStart(DateTime currentStart) {
    return switch (frequency) {
      RecurringFrequency.weekly =>
        DateTime(currentStart.year, currentStart.month, currentStart.day + 7),
      RecurringFrequency.monthly =>
        DateTime(currentStart.year, currentStart.month + 1),
      RecurringFrequency.yearly => DateTime(currentStart.year + 1),
    };
  }

  List<({String periodKey, DateTime dueDate})> dueOccurrences(
    DateTime referenceNow,
  ) {
    final today = DateTime(referenceNow.year, referenceNow.month, referenceNow.day);
    final createdDay = DateTime(createdAt.year, createdAt.month, createdAt.day);

    DateTime cursorStart;
    final lastKey = lastAppliedYearMonth;
    if (lastKey != null && lastKey.isNotEmpty) {
      final parsedLast = _parsePeriodStart(lastKey);
      if (parsedLast != null) {
        cursorStart = _nextPeriodStart(parsedLast);
      } else {
        cursorStart = _periodStart(today);
      }
    } else if (createdDay.isAfter(today)) {
      // Allows deterministic unit tests passing an older clock without setting createdAt.
      cursorStart = _periodStart(today);
    } else {
      cursorStart = _periodStart(createdDay);
    }

    final results = <({String periodKey, DateTime dueDate})>[];
    final currentPeriodStart = _periodStart(today);
    while (!cursorStart.isAfter(currentPeriodStart) &&
        results.length < maxCatchUpOccurrences) {
      final dueDate = scheduledDateForPeriod(cursorStart);
      if (dueDate.isAfter(today)) break;
      final key = periodKeyForDate(dueDate);
      if (key != lastKey) {
        results.add((periodKey: key, dueDate: dueDate));
      }
      cursorStart = _nextPeriodStart(cursorStart);
    }
    return results;
  }

  String scheduleSummary() {
    return switch (frequency) {
      RecurringFrequency.weekly => 'Her ${_weekdayNames[weekday - 1]}',
      RecurringFrequency.monthly => 'Her ayın $dayOfMonth. günü',
      RecurringFrequency.yearly =>
        'Her yıl $dayOfMonth ${_monthNames[monthOfYear - 1]}',
    };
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
    RecurringFrequency? frequency,
    int? weekday,
    int? monthOfYear,
    String? accountId,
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
      frequency: frequency ?? this.frequency,
      weekday: weekday ?? this.weekday,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      accountId: accountId ?? this.accountId,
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
      'frequency': frequency.storageKey,
      'weekday': weekday,
      'monthOfYear': monthOfYear,
      'accountId': accountId,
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
    final rawAccountId = json['accountId'] as String?;
    return RecurringRuleModel(
      id: json['id'] as String?,
      title: json['title'] as String,
      amount: (json['amount'] as num).toDouble(),
      categoryId: json['categoryId'] as String,
      type: json['type'] == 'income'
          ? TransactionType.income
          : TransactionType.expense,
      note: cleanedNote,
      dayOfMonth: (json['dayOfMonth'] as num?)?.toInt() ?? 1,
      frequency: RecurringFrequency.fromStorage(json['frequency'] as String?),
      weekday: (json['weekday'] as num?)?.toInt() ?? 1,
      monthOfYear: (json['monthOfYear'] as num?)?.toInt() ?? 1,
      accountId: (rawAccountId != null && rawAccountId.isNotEmpty)
          ? rawAccountId
          : defaultBankAccount.id,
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
      'frequency': frequency.storageKey,
      'weekday': weekday,
      'month_of_year': monthOfYear,
      'account_id': accountId,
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
    final rawAccountId = map['account_id'] as String?;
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
      frequency: RecurringFrequency.fromStorage(map['frequency'] as String?),
      weekday: (map['weekday'] as int?) ?? 1,
      monthOfYear: (map['month_of_year'] as int?) ?? 1,
      accountId: (rawAccountId != null && rawAccountId.isNotEmpty)
          ? rawAccountId
          : defaultBankAccount.id,
      mode: map['mode'] == 'auto' ? RecurringMode.auto : RecurringMode.manual,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      lastAppliedYearMonth: map['last_applied_ym'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }
}
