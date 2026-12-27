import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../repositories/expense_repository.dart';

abstract final class BackupService {
  static const int currentSchemaVersion = 3;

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
      'privacyMode': snapshot.privacyMode,
      'biometricLockEnabled': snapshot.biometricLockEnabled,
      'autoBackupEnabled': snapshot.autoBackupEnabled,
      'categories': snapshot.categories.map((c) => c.toJson()).toList(),
      'accounts': snapshot.accounts.map((a) => a.toJson()).toList(),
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

    final rawSchemaVersion = decoded['schemaVersion'];
    final int? schemaVersion;
    if (rawSchemaVersion == null) {
      schemaVersion = null;
    } else if (rawSchemaVersion is num) {
      schemaVersion = rawSchemaVersion.toInt();
    } else {
      throw const FormatException('Yedek sürüm bilgisi geçersiz.');
    }
    if (schemaVersion != null && schemaVersion > currentSchemaVersion) {
      throw FormatException(
        'Bu yedek sürümü ($schemaVersion) desteklenmiyor.',
      );
    }

    final categories = _parseCategories(decoded['categories']);
    final accounts = _parseAccounts(decoded['accounts']);
    final categoryIds = categories.map((c) => c.id).toSet();
    final accountIds = accounts.map((a) => a.id).toSet();

    final transactions = _parseTransactions(
      decoded['transactions'],
      validCategoryIds: categoryIds,
      validAccountIds: accountIds,
    );
    final budgets = _parseBudgets(
      decoded['budgets'],
      validCategoryIds: categoryIds,
    );
    final recurringRules = _parseRecurringRules(
      decoded['recurringRules'],
      validCategoryIds: categoryIds,
      validAccountIds: accountIds,
    );

    final themeStr = decoded['themeMode'] is String
        ? decoded['themeMode'] as String
        : null;
    final themeMode = switch (themeStr) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };

    final privacyMode = decoded['privacyMode'] is bool
        ? decoded['privacyMode'] as bool
        : false;
    final biometricLockEnabled = decoded['biometricLockEnabled'] is bool
        ? decoded['biometricLockEnabled'] as bool
        : false;
    final autoBackupEnabled = decoded['autoBackupEnabled'] is bool
        ? decoded['autoBackupEnabled'] as bool
        : true;

    return ExpenseStoreSnapshot(
      transactions: transactions,
      categories: categories,
      accounts: accounts,
      budgets: budgets,
      recurringRules: recurringRules,
      themeMode: themeMode,
      privacyMode: privacyMode,
      biometricLockEnabled: biometricLockEnabled,
      autoBackupEnabled: autoBackupEnabled,
    );
  }

  static List<CategoryModel> _parseCategories(Object? rawCategories) {
    final map = <String, CategoryModel>{};
    if (rawCategories != null && rawCategories is! List<dynamic>) {
      throw const FormatException('Kategori listesi geçersiz formatta.');
    }
    if (rawCategories is List<dynamic>) {
      for (final item in rawCategories) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Kategori verisi okunamadı.');
        }
        try {
          final cat = CategoryModel.fromJson(item);
          if (cat.id.trim().isEmpty || cat.name.trim().isEmpty) {
            throw const FormatException('Kategori adı veya kimliği boş olamaz.');
          }
          map[cat.id] = cat;
        } on FormatException {
          rethrow;
        } on Object {
          throw const FormatException('Kategori verisi bozuk veya eksik.');
        }
      }
    }
    if (map.isEmpty) {
      for (final cat in defaultCategories) {
        map[cat.id] = cat;
      }
    }
    map.putIfAbsent(fallbackExpenseCategory.id, () => fallbackExpenseCategory);
    map.putIfAbsent(fallbackIncomeCategory.id, () => fallbackIncomeCategory);
    return map.values.toList();
  }

  static List<AccountModel> _parseAccounts(Object? rawAccounts) {
    final map = <String, AccountModel>{};
    if (rawAccounts != null && rawAccounts is! List<dynamic>) {
      throw const FormatException('Hesap listesi geçersiz formatta.');
    }
    if (rawAccounts is List<dynamic>) {
      for (final item in rawAccounts) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Hesap verisi okunamadı.');
        }
        try {
          final account = AccountModel.fromJson(item);
          if (account.id.trim().isEmpty || account.name.trim().isEmpty) {
            throw const FormatException('Hesap adı veya kimliği boş olamaz.');
          }
          if (account.initialBalance.isNaN || account.initialBalance.isInfinite) {
            throw const FormatException('Hesap başlangıç bakiyesi geçersiz.');
          }
          map[account.id] = account;
        } on FormatException {
          rethrow;
        } on Object {
          throw const FormatException('Hesap verisi bozuk veya eksik.');
        }
      }
    }
    if (map.isEmpty) {
      for (final acc in defaultAccounts) {
        map[acc.id] = acc;
      }
    }
    map.putIfAbsent(defaultCashAccount.id, () => defaultCashAccount);
    return map.values.toList();
  }

  static List<TransactionModel> _parseTransactions(
    Object? rawTransactions, {
    required Set<String> validCategoryIds,
    required Set<String> validAccountIds,
  }) {
    final map = <String, TransactionModel>{};
    if (rawTransactions != null && rawTransactions is! List<dynamic>) {
      throw const FormatException('İşlem listesi geçersiz formatta.');
    }
    if (rawTransactions is List<dynamic>) {
      for (final item in rawTransactions) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('İşlem verisi okunamadı.');
        }
        try {
          var tx = TransactionModel.fromJson(item);
          if (tx.amount.isNaN || tx.amount.isInfinite || tx.amount <= 0) {
            throw const FormatException('İşlem tutarı sıfırdan büyük olmalıdır.');
          }
          if (!validCategoryIds.contains(tx.categoryId)) {
            final fallbackCat = tx.type == TransactionType.income
                ? fallbackIncomeCategory.id
                : fallbackExpenseCategory.id;
            tx = tx.copyWith(categoryId: fallbackCat);
          }
          if (!validAccountIds.contains(tx.accountId)) {
            tx = tx.copyWith(accountId: defaultCashAccount.id);
          }
          if (tx.toAccountId != null && !validAccountIds.contains(tx.toAccountId)) {
            tx = tx.copyWith(toAccountId: defaultCashAccount.id);
          }
          map[tx.id] = tx;
        } on FormatException {
          rethrow;
        } on Object {
          throw const FormatException('İşlem verisi bozuk veya eksik.');
        }
      }
    }
    final list = map.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  static List<BudgetModel> _parseBudgets(
    Object? rawBudgets, {
    required Set<String> validCategoryIds,
  }) {
    final map = <String, BudgetModel>{};
    if (rawBudgets != null && rawBudgets is! List<dynamic>) {
      throw const FormatException('Bütçe listesi geçersiz formatta.');
    }
    if (rawBudgets is List<dynamic>) {
      for (final item in rawBudgets) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Bütçe verisi okunamadı.');
        }
        try {
          final budget = BudgetModel.fromJson(item);
          if (budget.monthlyLimit.isNaN ||
              budget.monthlyLimit.isInfinite ||
              budget.monthlyLimit <= 0) {
            throw const FormatException('Bütçe limiti sıfırdan büyük olmalıdır.');
          }
          if (budget.categoryId != null &&
              !validCategoryIds.contains(budget.categoryId)) {
            continue;
          }
          map[budget.id] = budget;
        } on FormatException {
          rethrow;
        } on Object {
          throw const FormatException('Bütçe verisi bozuk veya eksik.');
        }
      }
    }
    return map.values.toList();
  }

  static List<RecurringRuleModel> _parseRecurringRules(
    Object? rawRules, {
    required Set<String> validCategoryIds,
    required Set<String> validAccountIds,
  }) {
    final map = <String, RecurringRuleModel>{};
    if (rawRules != null && rawRules is! List<dynamic>) {
      throw const FormatException('Tekrarlayan işlem listesi geçersiz formatta.');
    }
    if (rawRules is List<dynamic>) {
      for (final item in rawRules) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Tekrarlayan işlem verisi okunamadı.');
        }
        try {
          var rule = RecurringRuleModel.fromJson(item);
          if (rule.amount.isNaN || rule.amount.isInfinite || rule.amount <= 0) {
            throw const FormatException(
              'Tekrarlayan işlem tutarı sıfırdan büyük olmalıdır.',
            );
          }
          if (!validCategoryIds.contains(rule.categoryId)) {
            final fallbackCat = rule.type == TransactionType.income
                ? fallbackIncomeCategory.id
                : fallbackExpenseCategory.id;
            rule = rule.copyWith(categoryId: fallbackCat);
          }
          if (!validAccountIds.contains(rule.accountId)) {
            rule = rule.copyWith(accountId: defaultCashAccount.id);
          }
          map[rule.id] = rule;
        } on FormatException {
          rethrow;
        } on Object {
          throw const FormatException(
            'Tekrarlayan işlem verisi bozuk veya eksik.',
          );
        }
      }
    }
    return map.values.toList();
  }

  static String encodeTransactionsCsv(
    List<TransactionModel> transactions,
    List<CategoryModel> categories, {
    List<AccountModel> accounts = defaultAccounts,
  }) {
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln('Tarih;Tür;Başlık;Kategori;Tutar;Not;Hesap');

    for (final tx in transactions) {
      final dateStr =
          '${tx.date.day.toString().padLeft(2, '0')}.${tx.date.month.toString().padLeft(2, '0')}.${tx.date.year}';
      final typeStr = switch (tx.type) {
        TransactionType.income => 'Gelir',
        TransactionType.transfer => 'Transfer',
        TransactionType.expense => 'Gider',
      };
      final categoryName = tx.isTransfer
          ? 'Hesap Transferi'
          : categoryById(
              tx.categoryId,
              categories: categories,
              type: tx.type,
            ).name;
      final amountStr = tx.amount.toStringAsFixed(2).replaceAll('.', ',');
      final noteStr = tx.note ?? '';
      final fromAcc = accountById(tx.accountId, accounts: accounts);
      final accountStr = tx.isTransfer && tx.toAccountId != null
          ? '${fromAcc.name} -> ${accountById(tx.toAccountId!, accounts: accounts).name}'
          : fromAcc.name;

      buffer.writeln(
        [
          _escapeCsv(dateStr),
          _escapeCsv(typeStr),
          _escapeCsv(tx.title),
          _escapeCsv(categoryName),
          _escapeCsv(amountStr),
          _escapeCsv(noteStr),
          _escapeCsv(accountStr),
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
