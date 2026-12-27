import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../repositories/expense_repository.dart';

abstract final class BackupService {
  static const int currentSchemaVersion = 2;

  static String encodeBackupJson(ExpenseStoreSnapshot snapshot) {
    final themeStr = switch (snapshot.themeMode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    final payload = <String, dynamic>{
      'schemaVersion': currentSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'themeMode': themeStr,
      'categories': snapshot.categories.map((c) => c.toJson()).toList(),
      'transactions': snapshot.transactions.map((t) => t.toJson()).toList(),
      'budgets': snapshot.budgets.map((b) => b.toJson()).toList(),
      'recurringRules':
          snapshot.recurringRules.map((r) => r.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static ExpenseStoreSnapshot decodeBackupJson(String raw) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw.trim());
    } on FormatException {
      throw const FormatException('Geçersiz JSON yedek dosyası.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Yedek verisi beklenen JSON nesnesi değil.');
    }

    final schemaVersion = (decoded['schemaVersion'] as num?)?.toInt();
    if (schemaVersion != null && schemaVersion > currentSchemaVersion) {
      throw FormatException(
        'Bu yedek sürümü ($schemaVersion) desteklenmiyor.',
      );
    }

    final categories = <CategoryModel>[];
    final rawCategories = decoded['categories'];
    if (rawCategories is List<dynamic>) {
      for (final item in rawCategories) {
        if (item is Map<String, dynamic>) {
          categories.add(CategoryModel.fromJson(item));
        } else {
          throw const FormatException('Kategori verisi okunamadı.');
        }
      }
    }
    if (categories.isEmpty) {
      categories.addAll(defaultCategories);
    }
    // Guarantee protected fallback categories always exist.
    final catIds = categories.map((c) => c.id).toSet();
    if (!catIds.contains(fallbackExpenseCategory.id)) {
      categories.add(fallbackExpenseCategory);
    }
    if (!catIds.contains(fallbackIncomeCategory.id)) {
      categories.add(fallbackIncomeCategory);
    }

    final transactions = <TransactionModel>[];
    final rawTransactions = decoded['transactions'];
    if (rawTransactions is List<dynamic>) {
      for (final item in rawTransactions) {
        if (item is Map<String, dynamic>) {
          transactions.add(TransactionModel.fromJson(item));
        } else {
          throw const FormatException('İşlem verisi okunamadı.');
        }
      }
    } else if (rawTransactions != null) {
      throw const FormatException('İşlem listesi geçersiz formatta.');
    }
    transactions.sort((a, b) => b.date.compareTo(a.date));

    final budgets = <BudgetModel>[];
    final rawBudgets = decoded['budgets'];
    if (rawBudgets is List<dynamic>) {
      for (final item in rawBudgets) {
        if (item is Map<String, dynamic>) {
          budgets.add(BudgetModel.fromJson(item));
        } else {
          throw const FormatException('Bütçe verisi okunamadı.');
        }
      }
    }

    final recurringRules = <RecurringRuleModel>[];
    final rawRules = decoded['recurringRules'];
    if (rawRules is List<dynamic>) {
      for (final item in rawRules) {
        if (item is Map<String, dynamic>) {
          recurringRules.add(RecurringRuleModel.fromJson(item));
        } else {
          throw const FormatException('Tekrarlayan işlem verisi okunamadı.');
        }
      }
    }

    final themeStr = decoded['themeMode'] as String?;
    final themeMode = switch (themeStr) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };

    return ExpenseStoreSnapshot(
      transactions: transactions,
      categories: categories,
      budgets: budgets,
      recurringRules: recurringRules,
      themeMode: themeMode,
    );
  }

  static String encodeTransactionsCsv(
    List<TransactionModel> transactions,
    List<CategoryModel> categories,
  ) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln('Tarih;Tür;Başlık;Kategori;Tutar;Not');

    for (final tx in transactions) {
      final dateStr =
          '${tx.date.day.toString().padLeft(2, '0')}.${tx.date.month.toString().padLeft(2, '0')}.${tx.date.year}';
      final typeStr = tx.type == TransactionType.income ? 'Gelir' : 'Gider';
      final category = categoryById(
        tx.categoryId,
        categories: categories,
        type: tx.type,
      );
      final amountStr = tx.amount.toStringAsFixed(2).replaceAll('.', ',');
      final noteStr = tx.note ?? '';

      buffer.writeln(
        [
          _escapeCsv(dateStr),
          _escapeCsv(typeStr),
          _escapeCsv(tx.title),
          _escapeCsv(category.name),
          _escapeCsv(amountStr),
          _escapeCsv(noteStr),
        ].join(';'),
      );
    }

    return buffer.toString();
  }

  static String _escapeCsv(String value) {
    if (value.contains(';') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r')) {
      final escaped = value.replaceAll('"', '""');
      return '"$escaped"';
    }
    return value;
  }
}
