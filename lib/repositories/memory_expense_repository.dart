import 'package:flutter/material.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import 'expense_repository.dart';
import 'sqlite_expense_repository.dart';

class MemoryExpenseRepository implements ExpenseRepository {
  final Map<String, TransactionModel> _transactions = {};
  final Map<String, CategoryModel> _categories = {};
  final Map<String, AccountModel> _accounts = {};
  final Map<String, BudgetModel> _budgets = {};
  final Map<String, RecurringRuleModel> _recurringRules = {};
  final Map<String, String> _settings = {};
  ThemeMode _themeMode;

  MemoryExpenseRepository({
    List<TransactionModel> initialTransactions = const [],
    List<CategoryModel>? initialCategories,
    List<AccountModel>? initialAccounts,
    List<BudgetModel> initialBudgets = const [],
    List<RecurringRuleModel> initialRecurringRules = const [],
    ThemeMode initialThemeMode = ThemeMode.system,
    bool initialPrivacyMode = false,
    bool initialBiometricLockEnabled = false,
    bool initialAutoBackupEnabled = true,
  }) : _themeMode = initialThemeMode {
    for (final cat in initialCategories ?? defaultCategories) {
      _categories[cat.id] = cat;
    }
    for (final acc in initialAccounts ?? defaultAccounts) {
      _accounts[acc.id] = acc;
    }
    for (final tx in initialTransactions) {
      _transactions[tx.id] = tx;
    }
    for (final budget in initialBudgets) {
      _budgets[budget.id] = budget;
    }
    for (final rule in initialRecurringRules) {
      _recurringRules[rule.id] = rule;
    }
    _settings[SqliteExpenseRepository.settingPrivacyMode] =
        initialPrivacyMode ? '1' : '0';
    _settings[SqliteExpenseRepository.settingBiometricLock] =
        initialBiometricLockEnabled ? '1' : '0';
    _settings[SqliteExpenseRepository.settingAutoBackupEnabled] =
        initialAutoBackupEnabled ? '1' : '0';
  }

  @override
  Future<ExpenseStoreSnapshot> loadAll() async {
    final txList = _transactions.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final catList = _categories.values.toList()
      ..sort((a, b) {
        final kindCompare = a.kind.index.compareTo(b.kind.index);
        if (kindCompare != 0) return kindCompare;
        final orderCompare = a.sortOrder.compareTo(b.sortOrder);
        if (orderCompare != 0) return orderCompare;
        return a.name.compareTo(b.name);
      });
    final accList = _accounts.values.toList()
      ..sort((a, b) {
        final orderCompare = a.sortOrder.compareTo(b.sortOrder);
        if (orderCompare != 0) return orderCompare;
        return a.name.compareTo(b.name);
      });
    final ruleList = _recurringRules.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final lastBackupRaw =
        _settings[SqliteExpenseRepository.settingAutoBackupLastAt];

    return ExpenseStoreSnapshot(
      transactions: txList,
      categories: catList,
      accounts: accList,
      budgets: _budgets.values.toList(),
      recurringRules: ruleList,
      themeMode: _themeMode,
      privacyMode:
          _settings[SqliteExpenseRepository.settingPrivacyMode] == '1',
      biometricLockEnabled:
          _settings[SqliteExpenseRepository.settingBiometricLock] == '1',
      autoBackupEnabled:
          _settings[SqliteExpenseRepository.settingAutoBackupEnabled] != '0',
      autoBackupFolderUri:
          _settings[SqliteExpenseRepository.settingAutoBackupFolderUri],
      lastAutoBackupAt:
          lastBackupRaw != null ? DateTime.tryParse(lastBackupRaw) : null,
    );
  }

  @override
  Future<void> upsertTransaction(TransactionModel transaction) async {
    _transactions[transaction.id] = transaction;
  }

  @override
  Future<void> upsertTransactions(List<TransactionModel> transactions) async {
    for (final tx in transactions) {
      _transactions[tx.id] = tx;
    }
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _transactions.remove(id);
  }

  @override
  Future<void> deleteTransactionsByInstallmentGroup(String groupId) async {
    _transactions.removeWhere((_, tx) => tx.installmentGroupId == groupId);
  }

  @override
  Future<void> reassignCategory(
    String fromCategoryId,
    String toCategoryId,
  ) async {
    for (final entry in _transactions.entries.toList()) {
      if (entry.value.categoryId == fromCategoryId) {
        _transactions[entry.key] =
            entry.value.copyWith(categoryId: toCategoryId);
      }
    }
    for (final entry in _recurringRules.entries.toList()) {
      if (entry.value.categoryId == fromCategoryId) {
        _recurringRules[entry.key] =
            entry.value.copyWith(categoryId: toCategoryId);
      }
    }
  }

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    _categories[category.id] = category;
  }

  @override
  Future<void> deleteCategory(String id) async {
    _categories.remove(id);
    _budgets.removeWhere((_, b) => b.categoryId == id);
  }

  @override
  Future<void> upsertAccount(AccountModel account) async {
    _accounts[account.id] = account;
  }

  @override
  Future<void> deleteAccount(String id) async {
    _accounts.remove(id);
  }

  @override
  Future<void> reassignAccount(
    String fromAccountId,
    String toAccountId,
  ) async {
    for (final entry in _transactions.entries.toList()) {
      final tx = entry.value;
      var updated = tx;
      if (tx.accountId == fromAccountId) {
        updated = updated.copyWith(accountId: toAccountId);
      }
      if (tx.toAccountId == fromAccountId) {
        updated = updated.copyWith(toAccountId: toAccountId);
      }
      if (!identical(updated, tx)) {
        _transactions[entry.key] = updated;
      }
    }
    for (final entry in _recurringRules.entries.toList()) {
      if (entry.value.accountId == fromAccountId) {
        _recurringRules[entry.key] =
            entry.value.copyWith(accountId: toAccountId);
      }
    }
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    _budgets[budget.id] = budget;
  }

  @override
  Future<void> deleteBudget(String id) async {
    _budgets.remove(id);
  }

  @override
  Future<void> upsertRecurringRule(RecurringRuleModel rule) async {
    _recurringRules[rule.id] = rule;
  }

  @override
  Future<void> deleteRecurringRule(String id) async {
    _recurringRules.remove(id);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _themeMode = mode;
  }

  @override
  Future<void> saveSetting(String key, String? value) async {
    if (value == null) {
      _settings.remove(key);
    } else {
      _settings[key] = value;
    }
  }

  @override
  Future<void> replaceAll(ExpenseStoreSnapshot snapshot) async {
    _transactions
      ..clear()
      ..addEntries(snapshot.transactions.map((t) => MapEntry(t.id, t)));
    _categories
      ..clear()
      ..addEntries(snapshot.categories.map((c) => MapEntry(c.id, c)));
    _accounts
      ..clear()
      ..addEntries(snapshot.accounts.map((a) => MapEntry(a.id, a)));
    _budgets
      ..clear()
      ..addEntries(snapshot.budgets.map((b) => MapEntry(b.id, b)));
    _recurringRules
      ..clear()
      ..addEntries(snapshot.recurringRules.map((r) => MapEntry(r.id, r)));
    _themeMode = snapshot.themeMode;
    _settings[SqliteExpenseRepository.settingPrivacyMode] =
        snapshot.privacyMode ? '1' : '0';
    _settings[SqliteExpenseRepository.settingBiometricLock] =
        snapshot.biometricLockEnabled ? '1' : '0';
    _settings[SqliteExpenseRepository.settingAutoBackupEnabled] =
        snapshot.autoBackupEnabled ? '1' : '0';
  }

  @override
  Future<void> close() async {}
}
