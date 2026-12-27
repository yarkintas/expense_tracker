import 'package:flutter/material.dart';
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

  const ExpenseStoreSnapshot({
    required this.transactions,
    required this.categories,
    required this.budgets,
    required this.recurringRules,
    required this.themeMode,
  });
}

abstract class ExpenseRepository {
  Future<ExpenseStoreSnapshot> loadAll();

  Future<void> upsertTransaction(TransactionModel transaction);

  Future<void> deleteTransaction(String id);

  Future<void> reassignCategory(String fromCategoryId, String toCategoryId);

  Future<void> upsertCategory(CategoryModel category);

  Future<void> deleteCategory(String id);

  Future<void> upsertBudget(BudgetModel budget);

  Future<void> deleteBudget(String id);

  Future<void> upsertRecurringRule(RecurringRuleModel rule);

  Future<void> deleteRecurringRule(String id);

  Future<void> saveThemeMode(ThemeMode mode);

  Future<void> replaceAll(ExpenseStoreSnapshot snapshot);

  Future<void> close();
}
