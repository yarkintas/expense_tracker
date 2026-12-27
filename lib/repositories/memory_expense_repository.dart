import 'package:flutter/material.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import 'expense_repository.dart';

class MemoryExpenseRepository implements ExpenseRepository {
  final Map<String, TransactionModel> _transactions = {};
  final Map<String, CategoryModel> _categories = {};
  final Map<String, BudgetModel> _budgets = {};
  final Map<String, RecurringRuleModel> _recurringRules = {};
  ThemeMode _themeMode;

  MemoryExpenseRepository({
    List<TransactionModel> initialTransactions = const [],
    List<CategoryModel>? initialCategories,
    List<BudgetModel> initialBudgets = const [],
    List<RecurringRuleModel> initialRecurringRules = const [],
    ThemeMode initialThemeMode = ThemeMode.system,
  }) : _themeMode = initialThemeMode {
    for (final cat in initialCategories ?? defaultCategories) {
      _categories[cat.id] = cat;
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
    final ruleList = _recurringRules.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return ExpenseStoreSnapshot(
      transactions: txList,
      categories: catList,
      budgets: _budgets.values.toList(),
      recurringRules: ruleList,
      themeMode: _themeMode,
    );
  }

  @override
  Future<void> upsertTransaction(TransactionModel transaction) async {
    _transactions[transaction.id] = transaction;
  }

  @override
  Future<void> deleteTransaction(String id) async {
    _transactions.remove(id);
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
  Future<void> replaceAll(ExpenseStoreSnapshot snapshot) async {
    _transactions
      ..clear()
      ..addEntries(snapshot.transactions.map((t) => MapEntry(t.id, t)));
    _categories
      ..clear()
      ..addEntries(snapshot.categories.map((c) => MapEntry(c.id, c)));
    _budgets
      ..clear()
      ..addEntries(snapshot.budgets.map((b) => MapEntry(b.id, b)));
    _recurringRules
      ..clear()
      ..addEntries(snapshot.recurringRules.map((r) => MapEntry(r.id, r)));
    _themeMode = snapshot.themeMode;
  }

  @override
  Future<void> close() async {}
}
