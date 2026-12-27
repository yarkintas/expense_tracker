import 'dart:collection';
import 'package:flutter/material.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../repositories/expense_repository.dart';
import '../repositories/sqlite_expense_repository.dart';
import '../services/backup_service.dart';
import '../utils/formatters.dart';

class ExpenseProvider with ChangeNotifier {
  final ExpenseRepository _repository;
  final DateTime Function() _clock;

  List<TransactionModel> _transactions = [];
  List<CategoryModel> _categories = List<CategoryModel>.from(defaultCategories);
  List<BudgetModel> _budgets = [];
  List<RecurringRuleModel> _recurringRules = [];
  ThemeMode _themeMode = ThemeMode.system;
  bool _isLoaded = false;

  DateTime? _selectedMonth;
  TransactionType? _typeFilter;
  String? _categoryFilter;
  String _searchQuery = '';

  ExpenseProvider({
    ExpenseRepository? repository,
    bool autoLoad = true,
    DateTime? initialMonth,
    bool startAllTime = false,
    DateTime Function()? clock,
  })  : _repository = repository ?? SqliteExpenseRepository(),
        _clock = clock ?? DateTime.now {
    if (startAllTime) {
      _selectedMonth = null;
    } else if (initialMonth != null) {
      _selectedMonth = DateTime(initialMonth.year, initialMonth.month);
    } else {
      final now = _clock();
      _selectedMonth = DateTime(now.year, now.month);
    }
    if (autoLoad) {
      loadData();
    }
  }

  UnmodifiableListView<TransactionModel> get transactions =>
      UnmodifiableListView(_transactions);

  UnmodifiableListView<CategoryModel> get categories =>
      UnmodifiableListView(_categories);

  UnmodifiableListView<BudgetModel> get budgets =>
      UnmodifiableListView(_budgets);

  UnmodifiableListView<RecurringRuleModel> get recurringRules =>
      UnmodifiableListView(_recurringRules);

  ThemeMode get themeMode => _themeMode;

  bool get isLoaded => _isLoaded;

  DateTime? get selectedMonth => _selectedMonth;

  TransactionType? get typeFilter => _typeFilter;

  String? get categoryFilter => _categoryFilter;

  String get searchQuery => _searchQuery;

  bool get hasActiveFilters =>
      _typeFilter != null ||
      _categoryFilter != null ||
      _searchQuery.trim().isNotEmpty;

  DateTime get activeBudgetMonth {
    final selected = _selectedMonth;
    if (selected != null) return selected;
    final now = _clock();
    return DateTime(now.year, now.month);
  }

  List<CategoryModel> categoriesForType(TransactionType type) {
    final kind = type == TransactionType.income
        ? CategoryKind.income
        : CategoryKind.expense;
    return _categories.where((c) => c.kind == kind).toList();
  }

  CategoryModel resolveCategory(String id, {TransactionType? type}) {
    return categoryById(id, categories: _categories, type: type);
  }

  double get totalIncome => _transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => _transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get balance => totalIncome - totalExpense;

  List<TransactionModel> get periodTransactions {
    final month = _selectedMonth;
    if (month == null) return _transactions;
    return _transactions
        .where((t) => t.date.year == month.year && t.date.month == month.month)
        .toList();
  }

  double get periodIncome => periodTransactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get periodExpense => periodTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get periodBalance => periodIncome - periodExpense;

  double get previousMonthExpense {
    final month = _selectedMonth;
    if (month == null) return 0.0;
    final prev = DateTime(month.year, month.month - 1);
    return _transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.date.year == prev.year &&
              t.date.month == prev.month,
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  double? get expenseChangePercent {
    if (_selectedMonth == null) return null;
    final prev = previousMonthExpense;
    if (prev <= 0) return null;
    return ((periodExpense - prev) / prev) * 100;
  }

  double get dailyAverageExpense {
    final expenses = periodTransactions
        .where((t) => t.type == TransactionType.expense)
        .toList();
    if (expenses.isEmpty) return 0.0;

    final total = expenses.fold(0.0, (sum, t) => sum + t.amount);
    final month = _selectedMonth;
    if (month != null) {
      final now = _clock();
      final isCurrentMonth =
          month.year == now.year && month.month == now.month;
      final divisor = isCurrentMonth
          ? now.day.clamp(1, 31)
          : DateTime(month.year, month.month + 1, 0).day;
      return total / divisor;
    }

    var minDate = expenses.first.date;
    var maxDate = expenses.first.date;
    for (final tx in expenses) {
      if (tx.date.isBefore(minDate)) minDate = tx.date;
      if (tx.date.isAfter(maxDate)) maxDate = tx.date;
    }
    final start = DateTime(minDate.year, minDate.month, minDate.day);
    final end = DateTime(maxDate.year, maxDate.month, maxDate.day);
    final spanDays = end.difference(start).inDays + 1;
    return total / (spanDays < 1 ? 1 : spanDays);
  }

  ({CategoryModel category, double amount})? get topExpenseCategory {
    final sums = <String, double>{};
    for (final tx in periodTransactions) {
      if (tx.type == TransactionType.expense) {
        sums[tx.categoryId] = (sums[tx.categoryId] ?? 0.0) + tx.amount;
      }
    }
    if (sums.isEmpty) return null;
    MapEntry<String, double>? top;
    for (final entry in sums.entries) {
      if (top == null || entry.value > top.value) {
        top = entry;
      }
    }
    if (top == null) return null;
    return (
      category: resolveCategory(top.key, type: TransactionType.expense),
      amount: top.value,
    );
  }

  List<TransactionModel> get filteredTransactions {
    final normalizedQuery = Formatters.normalizeTurkish(_searchQuery);
    return periodTransactions.where((tx) {
      if (_typeFilter != null && tx.type != _typeFilter) {
        return false;
      }
      if (_categoryFilter != null && tx.categoryId != _categoryFilter) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;
      final category = resolveCategory(tx.categoryId, type: tx.type);
      final titleMatch =
          Formatters.normalizeTurkish(tx.title).contains(normalizedQuery);
      final catMatch =
          Formatters.normalizeTurkish(category.name).contains(normalizedQuery);
      final noteMatch = tx.note != null &&
          Formatters.normalizeTurkish(tx.note!).contains(normalizedQuery);
      return titleMatch || catMatch || noteMatch;
    }).toList();
  }

  BudgetModel? get overallBudget {
    for (final budget in _budgets) {
      if (budget.isOverall) return budget;
    }
    return null;
  }

  List<BudgetModel> get categoryBudgets =>
      _budgets.where((b) => !b.isOverall).toList();

  double spentForBudget(BudgetModel budget) {
    final targetMonth = activeBudgetMonth;
    return _transactions
        .where(
          (t) =>
              t.type == TransactionType.expense &&
              t.date.year == targetMonth.year &&
              t.date.month == targetMonth.month &&
              (budget.isOverall || t.categoryId == budget.categoryId),
        )
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  List<RecurringRuleModel> get pendingManualRecurringRules {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final currentYm = Formatters.yearMonthKey(now);
    return _recurringRules.where((rule) {
      if (!rule.isActive || rule.mode != RecurringMode.manual) return false;
      if (rule.lastAppliedYearMonth == currentYm) return false;
      final dueDate = rule.scheduledDateForMonth(now.year, now.month);
      return !dueDate.isAfter(today);
    }).toList();
  }

  Future<void> loadData() async {
    final snapshot = await _repository.loadAll();
    _transactions = List<TransactionModel>.from(snapshot.transactions)
      ..sort((a, b) => b.date.compareTo(a.date));
    _categories = List<CategoryModel>.from(snapshot.categories);
    _budgets = List<BudgetModel>.from(snapshot.budgets);
    _recurringRules = List<RecurringRuleModel>.from(snapshot.recurringRules);
    _themeMode = snapshot.themeMode;

    await _processDueAutoRecurringRules();

    _isLoaded = true;
    notifyListeners();
  }

  Future<int> processDueRecurringRules() async {
    final created = await _processDueAutoRecurringRules();
    if (created > 0) {
      notifyListeners();
    }
    return created;
  }

  Future<int> _processDueAutoRecurringRules() async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final currentYm = Formatters.yearMonthKey(now);
    var createdCount = 0;

    for (var i = 0; i < _recurringRules.length; i++) {
      final rule = _recurringRules[i];
      if (!rule.isActive || rule.mode != RecurringMode.auto) continue;
      if (rule.lastAppliedYearMonth == currentYm) continue;

      final dueDate = rule.scheduledDateForMonth(now.year, now.month);
      if (dueDate.isAfter(today)) continue;

      final alreadyExists = _transactions.any(
        (tx) =>
            tx.recurringRuleId == rule.id &&
            tx.date.year == now.year &&
            tx.date.month == now.month,
      );

      if (!alreadyExists) {
        final newTx = TransactionModel(
          title: rule.title,
          amount: rule.amount,
          categoryId: rule.categoryId,
          date: dueDate,
          type: rule.type,
          note: rule.note,
          recurringRuleId: rule.id,
        );
        await _repository.upsertTransaction(newTx);
        _transactions = [..._transactions, newTx]
          ..sort((a, b) => b.date.compareTo(a.date));
        createdCount++;
      }

      final updatedRule = rule.copyWith(lastAppliedYearMonth: currentYm);
      await _repository.upsertRecurringRule(updatedRule);
      _recurringRules[i] = updatedRule;
    }

    return createdCount;
  }

  void selectMonth(DateTime? month) {
    _selectedMonth = month == null ? null : DateTime(month.year, month.month);
    notifyListeners();
  }

  void goToPreviousMonth() {
    final base = _selectedMonth ?? activeBudgetMonth;
    _selectedMonth = DateTime(base.year, base.month - 1);
    notifyListeners();
  }

  void goToNextMonth() {
    final base = _selectedMonth ?? activeBudgetMonth;
    _selectedMonth = DateTime(base.year, base.month + 1);
    notifyListeners();
  }

  void selectCurrentMonth() {
    final now = _clock();
    _selectedMonth = DateTime(now.year, now.month);
    notifyListeners();
  }

  void selectAllTime() {
    _selectedMonth = null;
    notifyListeners();
  }

  void setTypeFilter(TransactionType? type) {
    _typeFilter = type;
    if (_categoryFilter != null && type != null) {
      final cat = resolveCategory(_categoryFilter!);
      final expectedKind = type == TransactionType.income
          ? CategoryKind.income
          : CategoryKind.expense;
      if (cat.kind != expectedKind) {
        _categoryFilter = null;
      }
    }
    notifyListeners();
  }

  void setCategoryFilter(String? categoryId) {
    _categoryFilter = categoryId;
    notifyListeners();
  }

  void toggleCategoryFilter(String categoryId) {
    _categoryFilter = _categoryFilter == categoryId ? null : categoryId;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearFilters() {
    _typeFilter = null;
    _categoryFilter = null;
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> addTransaction(TransactionModel tx) async {
    await _repository.upsertTransaction(tx);
    _transactions = [..._transactions, tx]
      ..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index == -1) return;

    await _repository.upsertTransaction(updated);
    final copy = [..._transactions];
    copy[index] = updated;
    copy.sort((a, b) => b.date.compareTo(a.date));
    _transactions = copy;
    notifyListeners();
  }

  Future<TransactionModel?> deleteTransaction(String id) async {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index == -1) return null;

    final removed = _transactions[index];
    await _repository.deleteTransaction(id);
    _transactions = [..._transactions]..removeAt(index);
    notifyListeners();
    return removed;
  }

  Future<void> restoreTransaction(TransactionModel tx) async {
    await addTransaction(tx);
  }

  Future<void> addCategory(CategoryModel category) async {
    await _repository.upsertCategory(category);
    _categories = [..._categories, category]
      ..sort(_compareCategories);
    notifyListeners();
  }

  Future<void> updateCategory(CategoryModel updated) async {
    final index = _categories.indexWhere((c) => c.id == updated.id);
    if (index == -1) return;

    await _repository.upsertCategory(updated);
    final copy = [..._categories];
    copy[index] = updated;
    copy.sort(_compareCategories);
    _categories = copy;
    notifyListeners();
  }

  Future<bool> deleteCategory(String id) async {
    final index = _categories.indexWhere((c) => c.id == id);
    if (index == -1) return false;

    final target = _categories[index];
    if (target.isProtectedFallback) return false;

    final fallbackId = target.kind == CategoryKind.income
        ? fallbackIncomeCategory.id
        : fallbackExpenseCategory.id;

    await _repository.reassignCategory(id, fallbackId);
    await _repository.deleteCategory(id);

    _transactions = _transactions
        .map(
          (tx) =>
              tx.categoryId == id ? tx.copyWith(categoryId: fallbackId) : tx,
        )
        .toList();
    _recurringRules = _recurringRules
        .map(
          (rule) => rule.categoryId == id
              ? rule.copyWith(categoryId: fallbackId)
              : rule,
        )
        .toList();
    _budgets = _budgets.where((b) => b.categoryId != id).toList();
    _categories = _categories.where((c) => c.id != id).toList();
    if (_categoryFilter == id) {
      _categoryFilter = null;
    }

    notifyListeners();
    return true;
  }

  static int _compareCategories(CategoryModel a, CategoryModel b) {
    final kindCompare = a.kind.index.compareTo(b.kind.index);
    if (kindCompare != 0) return kindCompare;
    final orderCompare = a.sortOrder.compareTo(b.sortOrder);
    if (orderCompare != 0) return orderCompare;
    return a.name.compareTo(b.name);
  }

  Future<void> setBudget({
    String? categoryId,
    required double monthlyLimit,
  }) async {
    final budget = BudgetModel.forCategory(
      categoryId: categoryId,
      monthlyLimit: monthlyLimit,
    );
    await _repository.upsertBudget(budget);
    final index = _budgets.indexWhere((b) => b.id == budget.id);
    if (index == -1) {
      _budgets = [..._budgets, budget];
    } else {
      final copy = [..._budgets];
      copy[index] = budget;
      _budgets = copy;
    }
    notifyListeners();
  }

  Future<void> deleteBudget(String id) async {
    await _repository.deleteBudget(id);
    _budgets = _budgets.where((b) => b.id != id).toList();
    notifyListeners();
  }

  Future<void> addRecurringRule(RecurringRuleModel rule) async {
    await _repository.upsertRecurringRule(rule);
    _recurringRules = [rule, ..._recurringRules];
    await _processDueAutoRecurringRules();
    notifyListeners();
  }

  Future<void> updateRecurringRule(RecurringRuleModel updated) async {
    final index = _recurringRules.indexWhere((r) => r.id == updated.id);
    if (index == -1) return;
    await _repository.upsertRecurringRule(updated);
    final copy = [..._recurringRules];
    copy[index] = updated;
    _recurringRules = copy;
    await _processDueAutoRecurringRules();
    notifyListeners();
  }

  Future<void> toggleRecurringRuleActive(String id, bool isActive) async {
    final index = _recurringRules.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final updated = _recurringRules[index].copyWith(isActive: isActive);
    await _repository.upsertRecurringRule(updated);
    final copy = [..._recurringRules];
    copy[index] = updated;
    _recurringRules = copy;
    if (isActive) {
      await _processDueAutoRecurringRules();
    }
    notifyListeners();
  }

  Future<void> deleteRecurringRule(String id) async {
    await _repository.deleteRecurringRule(id);
    _recurringRules = _recurringRules.where((r) => r.id != id).toList();
    notifyListeners();
  }

  Future<void> applyRecurringRuleNow(String ruleId) async {
    final index = _recurringRules.indexWhere((r) => r.id == ruleId);
    if (index == -1) return;
    final rule = _recurringRules[index];
    final now = _clock();
    final currentYm = Formatters.yearMonthKey(now);
    final dueDate = rule.scheduledDateForMonth(now.year, now.month);

    final newTx = TransactionModel(
      title: rule.title,
      amount: rule.amount,
      categoryId: rule.categoryId,
      date: dueDate,
      type: rule.type,
      note: rule.note,
      recurringRuleId: rule.id,
    );
    await _repository.upsertTransaction(newTx);
    _transactions = [..._transactions, newTx]
      ..sort((a, b) => b.date.compareTo(a.date));

    final updatedRule = rule.copyWith(lastAppliedYearMonth: currentYm);
    await _repository.upsertRecurringRule(updatedRule);
    final copy = [..._recurringRules];
    copy[index] = updatedRule;
    _recurringRules = copy;
    notifyListeners();
  }

  Future<void> skipRecurringRuleForCurrentMonth(String ruleId) async {
    final index = _recurringRules.indexWhere((r) => r.id == ruleId);
    if (index == -1) return;
    final now = _clock();
    final currentYm = Formatters.yearMonthKey(now);
    final updatedRule =
        _recurringRules[index].copyWith(lastAppliedYearMonth: currentYm);
    await _repository.upsertRecurringRule(updatedRule);
    final copy = [..._recurringRules];
    copy[index] = updatedRule;
    _recurringRules = copy;
    notifyListeners();
  }

  String exportBackupJson() {
    return BackupService.encodeBackupJson(
      ExpenseStoreSnapshot(
        transactions: _transactions,
        categories: _categories,
        budgets: _budgets,
        recurringRules: _recurringRules,
        themeMode: _themeMode,
      ),
    );
  }

  String exportTransactionsCsv({bool periodOnly = false}) {
    final list = periodOnly ? periodTransactions : _transactions;
    return BackupService.encodeTransactionsCsv(list, _categories);
  }

  Future<ExpenseStoreSnapshot> importBackupJson(String rawJson) async {
    final snapshot = BackupService.decodeBackupJson(rawJson);
    await _repository.replaceAll(snapshot);

    _transactions = List<TransactionModel>.from(snapshot.transactions)
      ..sort((a, b) => b.date.compareTo(a.date));
    _categories = List<CategoryModel>.from(snapshot.categories)
      ..sort(_compareCategories);
    _budgets = List<BudgetModel>.from(snapshot.budgets);
    _recurringRules = List<RecurringRuleModel>.from(snapshot.recurringRules);
    _themeMode = snapshot.themeMode;

    if (_categoryFilter != null &&
        !_categories.any((c) => c.id == _categoryFilter)) {
      _categoryFilter = null;
    }

    _isLoaded = true;
    notifyListeners();
    return snapshot;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _repository.saveThemeMode(mode);
  }
}
