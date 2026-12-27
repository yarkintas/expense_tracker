import 'package:flutter/material.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';

class ExpenseStoreSnapshot {
  final List<TransactionModel> transactions;
  final List<CategoryModel> categories;
  final List<BudgetModel> budgets;
  final List<RecurringRuleModel> recurringRules;
  final ThemeMode themeMode;
  final List<AccountModel> accounts;
  final bool privacyMode;
  final bool biometricLockEnabled;
  final bool autoBackupEnabled;
  final String? autoBackupFolderUri;
  final DateTime? lastAutoBackupAt;

  const ExpenseStoreSnapshot({
    required this.transactions,
    required this.categories,
    required this.budgets,
    required this.recurringRules,
    required this.themeMode,
    this.accounts = defaultAccounts,
    this.privacyMode = false,
    this.biometricLockEnabled = false,
    this.autoBackupEnabled = true,
    this.autoBackupFolderUri,
    this.lastAutoBackupAt,
  });
}

abstract class ExpenseRepository {
  Future<ExpenseStoreSnapshot> loadAll();

  Future<void> upsertTransaction(TransactionModel transaction);

  Future<void> upsertTransactions(List<TransactionModel> transactions);

  Future<void> deleteTransaction(String id);

  Future<void> deleteTransactionsByInstallmentGroup(String groupId);

  Future<void> reassignCategory(String fromCategoryId, String toCategoryId);

  Future<void> upsertCategory(CategoryModel category);

  Future<void> deleteCategory(String id);

  Future<void> upsertAccount(AccountModel account);

  Future<void> deleteAccount(String id);

  Future<void> reassignAccount(String fromAccountId, String toAccountId);

  Future<void> upsertBudget(BudgetModel budget);

  Future<void> deleteBudget(String id);

  Future<void> upsertRecurringRule(RecurringRuleModel rule);

  Future<void> deleteRecurringRule(String id);

  Future<void> saveThemeMode(ThemeMode mode);

  Future<void> saveSetting(String key, String? value);

  Future<void> replaceAll(ExpenseStoreSnapshot snapshot);

  Future<void> close();
}
