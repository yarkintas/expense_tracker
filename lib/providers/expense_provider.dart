import 'dart:async';
import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../repositories/expense_repository.dart';
import '../repositories/sqlite_expense_repository.dart';
import '../services/android_platform_service.dart';
import '../services/auto_backup_service.dart';
import '../services/backup_service.dart';
import '../services/biometric_auth_service.dart';
import '../utils/formatters.dart';

typedef TitleSuggestion = ({
  String title,
  String categoryId,
  String accountId,
  TransactionType type,
  double lastAmount,
});

typedef PendingRecurringOccurrence = ({
  RecurringRuleModel rule,
  String periodKey,
  DateTime dueDate,
  int pendingCount,
});

class ExpenseProvider with ChangeNotifier {
  final ExpenseRepository _repository;
  final bool _ownsRepository;
  final DateTime Function() _clock;
  final AndroidPlatformService androidPlatformService;
  final AutoBackupService autoBackupService;
  final BiometricAuthService biometricAuthService;

  List<TransactionModel> _transactions = [];
  List<CategoryModel> _categories = List<CategoryModel>.from(defaultCategories);
  List<AccountModel> _accounts = List<AccountModel>.from(defaultAccounts);
  List<BudgetModel> _budgets = [];
  List<RecurringRuleModel> _recurringRules = [];
  ThemeMode _themeMode = ThemeMode.system;
  bool _isPrivacyMode = false;
  bool _biometricLockEnabled = false;
  bool _autoBackupEnabled = true;
  String? _autoBackupFolderUri;
  DateTime? _lastAutoBackupAt;
  bool _isLoaded = false;
  bool _disposed = false;
  bool _suppressNextResumeLock = false;
  Timer? _autoBackupTimer;

  DateTime? _selectedMonth;
  TransactionType? _typeFilter;
  String? _categoryFilter;
  String? _accountFilter;
  String _searchQuery = '';

  ExpenseProvider({
    ExpenseRepository? repository,
    bool autoLoad = true,
    DateTime? initialMonth,
    bool startAllTime = false,
    DateTime Function()? clock,
    AndroidPlatformService? androidPlatformService,
    AutoBackupService? autoBackupService,
    BiometricAuthService? biometricAuthService,
  })  : _repository = repository ?? SqliteExpenseRepository(),
        _ownsRepository = repository == null,
        _clock = clock ?? DateTime.now,
        androidPlatformService = androidPlatformService ??
            ((repository != null && !autoLoad)
                ? const NoopAndroidPlatformService()
                : MethodChannelAndroidPlatformService()),
        autoBackupService = autoBackupService ??
            ((repository != null && !autoLoad)
                ? const NoopAutoBackupService()
                : FileAutoBackupService(
                    platformService: androidPlatformService ??
                        MethodChannelAndroidPlatformService(),
                  )),
        biometricAuthService = biometricAuthService ??
            ((repository != null && !autoLoad)
                ? const NoopBiometricAuthService()
                : LocalBiometricAuthService()) {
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

  UnmodifiableListView<AccountModel> get accounts =>
      UnmodifiableListView(_accounts);

  UnmodifiableListView<BudgetModel> get budgets =>
      UnmodifiableListView(_budgets);

  UnmodifiableListView<RecurringRuleModel> get recurringRules =>
      UnmodifiableListView(_recurringRules);

  ThemeMode get themeMode => _themeMode;

  bool get isPrivacyMode => _isPrivacyMode;

  bool get biometricLockEnabled => _biometricLockEnabled;

  bool get autoBackupEnabled => _autoBackupEnabled;

  String? get autoBackupFolderUri => _autoBackupFolderUri;

  DateTime? get lastAutoBackupAt => _lastAutoBackupAt;

  bool get isLoaded => _isLoaded;

  DateTime get currentNow => _clock();

  DateTime? get selectedMonth => _selectedMonth;

  DateTime get chartReferenceDate {
    final now = _clock();
    final month = _selectedMonth;
    if (month == null || (month.year == now.year && month.month == now.month)) {
      return now;
    }
    return DateTime(month.year, month.month + 1, 0);
  }

  TransactionType? get typeFilter => _typeFilter;

  String? get categoryFilter => _categoryFilter;

  String? get accountFilter => _accountFilter;

  String get searchQuery => _searchQuery;

  bool get hasActiveFilters =>
      _typeFilter != null ||
      _categoryFilter != null ||
      _accountFilter != null ||
      _searchQuery.trim().isNotEmpty;

  DateTime get activeBudgetMonth {
    final selected = _selectedMonth;
    if (selected != null) return selected;
    final now = _clock();
    return DateTime(now.year, now.month);
  }

  void suppressNextLock() {
    _suppressNextResumeLock = true;
  }

  bool consumeLockSuppression() {
    final value = _suppressNextResumeLock;
    _suppressNextResumeLock = false;
    return value;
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

  AccountModel resolveAccount(String id) {
    return accountById(id, accounts: _accounts);
  }

  double balanceForAccount(String accountId) {
    final account = resolveAccount(accountId);
    var balance = account.initialBalance;
    for (final tx in _transactions) {
      switch (tx.type) {
        case TransactionType.income:
          if (tx.accountId == accountId) {
            balance += tx.amount;
          }
        case TransactionType.expense:
          if (tx.accountId == accountId) {
            balance -= tx.amount;
          }
        case TransactionType.transfer:
          if (tx.accountId == accountId) {
            balance -= tx.amount;
          }
          if (tx.toAccountId == accountId) {
            balance += tx.amount;
          }
      }
    }
    return balance;
  }

  double get totalAccountsBalance =>
      _accounts.fold(0.0, (sum, acc) => sum + balanceForAccount(acc.id));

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
      if (_categoryFilter != null &&
          (tx.isTransfer || tx.categoryId != _categoryFilter)) {
        return false;
      }
      if (_accountFilter != null &&
          tx.accountId != _accountFilter &&
          tx.toAccountId != _accountFilter) {
        return false;
      }
      if (normalizedQuery.isEmpty) return true;
      final titleMatch =
          Formatters.normalizeTurkish(tx.title).contains(normalizedQuery);
      final categoryLabel = tx.isTransfer
          ? 'transfer hesap transferi'
          : Formatters.normalizeTurkish(
              resolveCategory(tx.categoryId, type: tx.type).name,
            );
      final catMatch = categoryLabel.contains(normalizedQuery);
      final fromAccountName =
          Formatters.normalizeTurkish(resolveAccount(tx.accountId).name);
      final toAccountName = tx.toAccountId != null
          ? Formatters.normalizeTurkish(resolveAccount(tx.toAccountId!).name)
          : '';
      final accountMatch = fromAccountName.contains(normalizedQuery) ||
          (toAccountName.isNotEmpty && toAccountName.contains(normalizedQuery));
      final noteMatch = tx.note != null &&
          Formatters.normalizeTurkish(tx.note!).contains(normalizedQuery);
      return titleMatch || catMatch || accountMatch || noteMatch;
    }).toList();
  }

  List<TitleSuggestion> titleSuggestionsFor(TransactionType type) {
    if (type == TransactionType.transfer) return const [];
    final buckets = <String, ({
      String title,
      String categoryId,
      String accountId,
      double lastAmount,
      DateTime latestDate,
      int count,
    })>{};

    for (final tx in _transactions) {
      if (tx.type != type) continue;
      final trimmed = tx.title.trim();
      if (trimmed.isEmpty) continue;
      final key = Formatters.normalizeTurkish(trimmed);
      final existing = buckets[key];
      if (existing == null) {
        buckets[key] = (
          title: trimmed,
          categoryId: tx.categoryId,
          accountId: tx.accountId,
          lastAmount: tx.amount,
          latestDate: tx.date,
          count: 1,
        );
      } else {
        final isNewer = tx.date.isAfter(existing.latestDate);
        buckets[key] = (
          title: isNewer ? trimmed : existing.title,
          categoryId: isNewer ? tx.categoryId : existing.categoryId,
          accountId: isNewer ? tx.accountId : existing.accountId,
          lastAmount: isNewer ? tx.amount : existing.lastAmount,
          latestDate: isNewer ? tx.date : existing.latestDate,
          count: existing.count + 1,
        );
      }
    }

    final sorted = buckets.values.toList()
      ..sort((a, b) {
        final countCompare = b.count.compareTo(a.count);
        if (countCompare != 0) return countCompare;
        return b.latestDate.compareTo(a.latestDate);
      });

    return sorted
        .map(
          (item) => (
            title: item.title,
            categoryId: item.categoryId,
            accountId: item.accountId,
            type: type,
            lastAmount: item.lastAmount,
          ),
        )
        .toList();
  }

  BudgetModel? get overallBudget {
    for (final budget in _budgets) {
      if (budget.isOverall) return budget;
    }
    return null;
  }

  BudgetModel? budgetForCategory(String? categoryId) {
    final targetId = BudgetModel.idForCategory(categoryId);
    for (final budget in _budgets) {
      if (budget.id == targetId) return budget;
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

  List<PendingRecurringOccurrence> get pendingManualOccurrences {
    final now = _clock();
    final results = <PendingRecurringOccurrence>[];
    for (final rule in _recurringRules) {
      if (!rule.isActive || rule.mode != RecurringMode.manual) continue;
      final dueList = rule.dueOccurrences(now).where((occ) {
        return !_transactions.any(
          (tx) =>
              tx.recurringRuleId == rule.id &&
              rule.periodKeyForDate(tx.date) == occ.periodKey,
        );
      }).toList();
      if (dueList.isEmpty) continue;
      final earliest = dueList.first;
      results.add(
        (
          rule: rule,
          periodKey: earliest.periodKey,
          dueDate: earliest.dueDate,
          pendingCount: dueList.length,
        ),
      );
    }
    return results;
  }

  List<RecurringRuleModel> get pendingManualRecurringRules =>
      pendingManualOccurrences.map((e) => e.rule).toList();

  Future<void> loadData() async {
    final snapshot = await _repository.loadAll();
    _transactions = List<TransactionModel>.from(snapshot.transactions);
    _categories = List<CategoryModel>.from(snapshot.categories);
    _accounts = List<AccountModel>.from(snapshot.accounts)
      ..sort(_compareAccounts);
    _budgets = List<BudgetModel>.from(snapshot.budgets);
    _recurringRules = List<RecurringRuleModel>.from(snapshot.recurringRules);
    _themeMode = snapshot.themeMode;
    _isPrivacyMode = snapshot.privacyMode;
    _biometricLockEnabled = snapshot.biometricLockEnabled;
    _autoBackupEnabled = snapshot.autoBackupEnabled;
    _autoBackupFolderUri = snapshot.autoBackupFolderUri;
    _lastAutoBackupAt = snapshot.lastAutoBackupAt;

    await _processDueAutoRecurringRules();

    _isLoaded = true;
    _safeNotify();
    unawaited(syncHomeWidget());
  }

  Future<int> processDueRecurringRules() async {
    final created = await _processDueAutoRecurringRules();
    if (created > 0) {
      _afterDataChanged();
      _safeNotify();
    }
    return created;
  }

  Future<int> _processDueAutoRecurringRules() async {
    final now = _clock();
    var createdCount = 0;

    for (var i = 0; i < _recurringRules.length; i++) {
      final rule = _recurringRules[i];
      if (!rule.isActive || rule.mode != RecurringMode.auto) continue;

      final dueList = rule.dueOccurrences(now);
      if (dueList.isEmpty) continue;

      final newItems = <TransactionModel>[];
      for (final occ in dueList) {
        final alreadyExists = _transactions.any(
              (tx) =>
                  tx.recurringRuleId == rule.id &&
                  rule.periodKeyForDate(tx.date) == occ.periodKey,
            ) ||
            newItems.any(
              (tx) => rule.periodKeyForDate(tx.date) == occ.periodKey,
            );
        if (alreadyExists) continue;

        newItems.add(
          TransactionModel(
            title: rule.title,
            amount: rule.amount,
            categoryId: rule.categoryId,
            accountId: rule.accountId,
            date: occ.dueDate,
            type: rule.type,
            note: rule.note,
            recurringRuleId: rule.id,
          ),
        );
      }

      if (newItems.isNotEmpty) {
        await _repository.upsertTransactions(newItems);
        _transactions = [...newItems, ..._transactions]
          ..sort(_compareTransactions);
        createdCount += newItems.length;
      }

      final latestKey = dueList.last.periodKey;
      final updatedRule = rule.copyWith(lastAppliedYearMonth: latestKey);
      await _repository.upsertRecurringRule(updatedRule);
      _recurringRules[i] = updatedRule;
    }

    return createdCount;
  }

  static int _compareTransactions(TransactionModel a, TransactionModel b) =>
      b.date.compareTo(a.date);

  static int _compareCategories(CategoryModel a, CategoryModel b) {
    final kindCompare = a.kind.index.compareTo(b.kind.index);
    if (kindCompare != 0) return kindCompare;
    final orderCompare = a.sortOrder.compareTo(b.sortOrder);
    if (orderCompare != 0) return orderCompare;
    return a.name.compareTo(b.name);
  }

  static int _compareAccounts(AccountModel a, AccountModel b) {
    final orderCompare = a.sortOrder.compareTo(b.sortOrder);
    if (orderCompare != 0) return orderCompare;
    return a.name.compareTo(b.name);
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _afterDataChanged() {
    unawaited(syncHomeWidget());
    _scheduleAutoBackup();
  }

  void _scheduleAutoBackup() {
    if (!_autoBackupEnabled || autoBackupService is NoopAutoBackupService) {
      return;
    }
    _autoBackupTimer?.cancel();
    _autoBackupTimer = Timer(const Duration(milliseconds: 800), () {
      if (!_disposed && _autoBackupEnabled) {
        unawaited(runAutoBackupNow(silent: true));
      }
    });
  }

  Future<void> syncHomeWidget() async {
    final now = _clock();
    final monthTx = _transactions.where(
      (t) => t.date.year == now.year && t.date.month == now.month,
    );
    var income = 0.0;
    var expense = 0.0;
    for (final tx in monthTx) {
      if (tx.type == TransactionType.income) {
        income += tx.amount;
      } else if (tx.type == TransactionType.expense) {
        expense += tx.amount;
      }
    }
    final netBalance = income - expense;

    await androidPlatformService.updateHomeWidget(
      periodLabel: Formatters.monthYear(now),
      balanceText: Formatters.currency(netBalance, masked: _isPrivacyMode),
      incomeText: Formatters.currency(income, masked: _isPrivacyMode),
      expenseText: Formatters.currency(expense, masked: _isPrivacyMode),
      isPrivacyMode: _isPrivacyMode,
    );
  }

  void selectMonth(DateTime? month) {
    _selectedMonth = month == null ? null : DateTime(month.year, month.month);
    _safeNotify();
  }

  void goToPreviousMonth() {
    final base = _selectedMonth ?? activeBudgetMonth;
    _selectedMonth = DateTime(base.year, base.month - 1);
    _safeNotify();
  }

  void goToNextMonth() {
    final base = _selectedMonth ?? activeBudgetMonth;
    _selectedMonth = DateTime(base.year, base.month + 1);
    _safeNotify();
  }

  void selectCurrentMonth() {
    final now = _clock();
    _selectedMonth = DateTime(now.year, now.month);
    _safeNotify();
  }

  void selectAllTime() {
    _selectedMonth = null;
    _safeNotify();
  }

  void setTypeFilter(TransactionType? type) {
    _typeFilter = type;
    if (type == TransactionType.transfer) {
      _categoryFilter = null;
    } else if (_categoryFilter != null && type != null) {
      final cat = resolveCategory(_categoryFilter!);
      final expectedKind = type == TransactionType.income
          ? CategoryKind.income
          : CategoryKind.expense;
      if (cat.kind != expectedKind) {
        _categoryFilter = null;
      }
    }
    _safeNotify();
  }

  void setCategoryFilter(String? categoryId) {
    _categoryFilter = categoryId;
    if (categoryId != null && _typeFilter == TransactionType.transfer) {
      _typeFilter = null;
    }
    _safeNotify();
  }

  void toggleCategoryFilter(String categoryId) {
    _categoryFilter = _categoryFilter == categoryId ? null : categoryId;
    if (_categoryFilter != null && _typeFilter == TransactionType.transfer) {
      _typeFilter = null;
    }
    _safeNotify();
  }

  void setAccountFilter(String? accountId) {
    _accountFilter = accountId;
    _safeNotify();
  }

  void toggleAccountFilter(String accountId) {
    _accountFilter = _accountFilter == accountId ? null : accountId;
    _safeNotify();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _safeNotify();
  }

  void clearFilters() {
    _typeFilter = null;
    _categoryFilter = null;
    _accountFilter = null;
    _searchQuery = '';
    _safeNotify();
  }

  Future<void> addTransaction(TransactionModel tx) async {
    await _repository.upsertTransaction(tx);
    _transactions = [tx, ..._transactions]..sort(_compareTransactions);
    _afterDataChanged();
    _safeNotify();
  }

  Future<List<TransactionModel>> addInstallmentExpense({
    required String title,
    required double amount,
    required bool amountIsTotal,
    required int installmentCount,
    required String categoryId,
    required String accountId,
    required DateTime firstDate,
    String? note,
  }) async {
    final count = installmentCount.clamp(1, 36);
    if (count == 1) {
      final single = TransactionModel(
        title: title,
        amount: amount,
        categoryId: categoryId,
        accountId: accountId,
        date: firstDate,
        type: TransactionType.expense,
        note: note,
      );
      await addTransaction(single);
      return [single];
    }

    final groupId = const Uuid().v4();
    final created = <TransactionModel>[];

    final int baseCents;
    final int remainderCents;
    if (amountIsTotal) {
      final totalCents = (amount * 100).round();
      baseCents = totalCents ~/ count;
      remainderCents = totalCents - (baseCents * count);
    } else {
      baseCents = (amount * 100).round();
      remainderCents = 0;
    }

    for (var i = 0; i < count; i++) {
      final cents = baseCents + (i < remainderCents ? 1 : 0);
      final targetMonthStart = DateTime(firstDate.year, firstDate.month + i, 1);
      final lastDay =
          DateTime(targetMonthStart.year, targetMonthStart.month + 1, 0).day;
      final clampedDay = firstDate.day.clamp(1, lastDay);
      final scheduledDate = DateTime(
        targetMonthStart.year,
        targetMonthStart.month,
        clampedDay,
        firstDate.hour,
        firstDate.minute,
        firstDate.second,
      );

      created.add(
        TransactionModel(
          title: title,
          amount: cents / 100.0,
          categoryId: categoryId,
          accountId: accountId,
          date: scheduledDate,
          type: TransactionType.expense,
          note: note,
          installmentGroupId: groupId,
          installmentIndex: i + 1,
          installmentTotal: count,
        ),
      );
    }

    await _repository.upsertTransactions(created);
    _transactions = [...created, ..._transactions]..sort(_compareTransactions);
    _afterDataChanged();
    _safeNotify();
    return created;
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index == -1) return;

    await _repository.upsertTransaction(updated);
    final copy = [..._transactions];
    copy[index] = updated;
    copy.sort(_compareTransactions);
    _transactions = copy;
    _afterDataChanged();
    _safeNotify();
  }

  Future<TransactionModel?> deleteTransaction(String id) async {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index == -1) return null;

    final removed = _transactions[index];
    await _repository.deleteTransaction(id);
    _transactions = [..._transactions]..removeAt(index);
    _afterDataChanged();
    _safeNotify();
    return removed;
  }

  Future<List<TransactionModel>> deleteInstallmentGroup(String groupId) async {
    final removed = _transactions
        .where((tx) => tx.installmentGroupId == groupId)
        .toList();
    if (removed.isEmpty) return const [];

    await _repository.deleteTransactionsByInstallmentGroup(groupId);
    _transactions = _transactions
        .where((tx) => tx.installmentGroupId != groupId)
        .toList();
    _afterDataChanged();
    _safeNotify();
    return removed;
  }

  Future<void> restoreTransaction(TransactionModel tx) async {
    await addTransaction(tx);
  }

  Future<void> restoreTransactions(List<TransactionModel> transactions) async {
    if (transactions.isEmpty) return;
    await _repository.upsertTransactions(transactions);
    _transactions = [...transactions, ..._transactions]
      ..sort(_compareTransactions);
    _afterDataChanged();
    _safeNotify();
  }

  Future<void> addCategory(CategoryModel category) async {
    await _repository.upsertCategory(category);
    _categories = [..._categories, category]..sort(_compareCategories);
    _afterDataChanged();
    _safeNotify();
  }

  Future<void> updateCategory(CategoryModel updated) async {
    final index = _categories.indexWhere((c) => c.id == updated.id);
    if (index == -1) return;

    await _repository.upsertCategory(updated);
    final copy = [..._categories];
    copy[index] = updated;
    copy.sort(_compareCategories);
    _categories = copy;
    _afterDataChanged();
    _safeNotify();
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

    _afterDataChanged();
    _safeNotify();
    return true;
  }

  Future<void> addAccount(AccountModel account) async {
    await _repository.upsertAccount(account);
    _accounts = [..._accounts, account]..sort(_compareAccounts);
    _afterDataChanged();
    _safeNotify();
  }

  Future<void> updateAccount(AccountModel updated) async {
    final index = _accounts.indexWhere((a) => a.id == updated.id);
    if (index == -1) return;

    await _repository.upsertAccount(updated);
    final copy = [..._accounts];
    copy[index] = updated;
    copy.sort(_compareAccounts);
    _accounts = copy;
    _afterDataChanged();
    _safeNotify();
  }

  Future<bool> deleteAccount(String id) async {
    final index = _accounts.indexWhere((a) => a.id == id);
    if (index == -1) return false;

    final target = _accounts[index];
    if (target.isProtectedFallback) return false;

    final fallbackId = defaultCashAccount.id;
    await _repository.reassignAccount(id, fallbackId);
    await _repository.deleteAccount(id);

    _transactions = _transactions.map((tx) {
      var updated = tx;
      if (tx.accountId == id) {
        updated = updated.copyWith(accountId: fallbackId);
      }
      if (tx.toAccountId == id) {
        updated = updated.copyWith(toAccountId: fallbackId);
      }
      return updated;
    }).toList();
    _recurringRules = _recurringRules
        .map(
          (rule) => rule.accountId == id
              ? rule.copyWith(accountId: fallbackId)
              : rule,
        )
        .toList();
    _accounts = _accounts.where((a) => a.id != id).toList();
    if (_accountFilter == id) {
      _accountFilter = null;
    }

    _afterDataChanged();
    _safeNotify();
    return true;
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
    _afterDataChanged();
    _safeNotify();
  }

  Future<BudgetModel?> deleteBudget(String id) async {
    final index = _budgets.indexWhere((b) => b.id == id);
    if (index == -1) return null;
    final removed = _budgets[index];
    await _repository.deleteBudget(id);
    _budgets = _budgets.where((b) => b.id != id).toList();
    _afterDataChanged();
    _safeNotify();
    return removed;
  }

  Future<void> restoreBudget(BudgetModel budget) async {
    await _repository.upsertBudget(budget);
    final index = _budgets.indexWhere((b) => b.id == budget.id);
    if (index == -1) {
      _budgets = [..._budgets, budget];
    } else {
      final copy = [..._budgets];
      copy[index] = budget;
      _budgets = copy;
    }
    _afterDataChanged();
    _safeNotify();
  }

  Future<void> addRecurringRule(RecurringRuleModel rule) async {
    await _repository.upsertRecurringRule(rule);
    _recurringRules = [rule, ..._recurringRules];
    await _processDueAutoRecurringRules();
    _afterDataChanged();
    _safeNotify();
  }

  Future<void> updateRecurringRule(RecurringRuleModel updated) async {
    final index = _recurringRules.indexWhere((r) => r.id == updated.id);
    if (index == -1) return;
    await _repository.upsertRecurringRule(updated);
    final copy = [..._recurringRules];
    copy[index] = updated;
    _recurringRules = copy;
    await _processDueAutoRecurringRules();
    _afterDataChanged();
    _safeNotify();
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
    _afterDataChanged();
    _safeNotify();
  }

  Future<RecurringRuleModel?> deleteRecurringRule(String id) async {
    final index = _recurringRules.indexWhere((r) => r.id == id);
    if (index == -1) return null;
    final removed = _recurringRules[index];
    await _repository.deleteRecurringRule(id);
    _recurringRules = _recurringRules.where((r) => r.id != id).toList();
    _afterDataChanged();
    _safeNotify();
    return removed;
  }

  Future<void> restoreRecurringRule(RecurringRuleModel rule) async {
    await _repository.upsertRecurringRule(rule);
    _recurringRules = [rule, ..._recurringRules];
    _afterDataChanged();
    _safeNotify();
  }

  Future<void> applyRecurringRuleNow(String ruleId) async {
    final index = _recurringRules.indexWhere((r) => r.id == ruleId);
    if (index == -1) return;
    final rule = _recurringRules[index];
    final now = _clock();
    final dueList = rule.dueOccurrences(now).where((occ) {
      return !_transactions.any(
        (tx) =>
            tx.recurringRuleId == rule.id &&
            rule.periodKeyForDate(tx.date) == occ.periodKey,
      );
    }).toList();

    final String targetPeriodKey;
    final DateTime dueDate;
    if (dueList.isNotEmpty) {
      targetPeriodKey = dueList.first.periodKey;
      dueDate = dueList.first.dueDate;
    } else {
      dueDate = rule.scheduledDateForPeriod(now);
      targetPeriodKey = rule.periodKeyForDate(dueDate);
    }

    final newTx = TransactionModel(
      title: rule.title,
      amount: rule.amount,
      categoryId: rule.categoryId,
      accountId: rule.accountId,
      date: dueDate,
      type: rule.type,
      note: rule.note,
      recurringRuleId: rule.id,
    );
    await _repository.upsertTransaction(newTx);
    _transactions = [newTx, ..._transactions]..sort(_compareTransactions);

    final updatedRule = rule.copyWith(lastAppliedYearMonth: targetPeriodKey);
    await _repository.upsertRecurringRule(updatedRule);
    final copy = [..._recurringRules];
    copy[index] = updatedRule;
    _recurringRules = copy;
    _afterDataChanged();
    _safeNotify();
  }

  Future<void> skipRecurringRuleForCurrentMonth(String ruleId) async {
    final index = _recurringRules.indexWhere((r) => r.id == ruleId);
    if (index == -1) return;
    final rule = _recurringRules[index];
    final now = _clock();
    final dueList = rule.dueOccurrences(now).where((occ) {
      return !_transactions.any(
        (tx) =>
            tx.recurringRuleId == rule.id &&
            rule.periodKeyForDate(tx.date) == occ.periodKey,
      );
    }).toList();

    final targetPeriodKey = dueList.isNotEmpty
        ? dueList.first.periodKey
        : rule.periodKeyForDate(rule.scheduledDateForPeriod(now));

    final updatedRule = rule.copyWith(lastAppliedYearMonth: targetPeriodKey);
    await _repository.upsertRecurringRule(updatedRule);
    final copy = [..._recurringRules];
    copy[index] = updatedRule;
    _recurringRules = copy;
    _afterDataChanged();
    _safeNotify();
  }

  String exportBackupJson() {
    return BackupService.encodeBackupJson(
      ExpenseStoreSnapshot(
        transactions: _transactions,
        categories: _categories,
        accounts: _accounts,
        budgets: _budgets,
        recurringRules: _recurringRules,
        themeMode: _themeMode,
        privacyMode: _isPrivacyMode,
        biometricLockEnabled: _biometricLockEnabled,
        autoBackupEnabled: _autoBackupEnabled,
      ),
    );
  }

  String exportTransactionsCsv({bool periodOnly = false}) {
    final list = periodOnly ? periodTransactions : _transactions;
    return BackupService.encodeTransactionsCsv(
      list,
      _categories,
      accounts: _accounts,
    );
  }

  Future<ExpenseStoreSnapshot> importBackupJson(String rawJson) async {
    final snapshot = BackupService.decodeBackupJson(rawJson);
    await _repository.replaceAll(snapshot);

    _transactions = List<TransactionModel>.from(snapshot.transactions)
      ..sort(_compareTransactions);
    _categories = List<CategoryModel>.from(snapshot.categories)
      ..sort(_compareCategories);
    _accounts = List<AccountModel>.from(snapshot.accounts)
      ..sort(_compareAccounts);
    _budgets = List<BudgetModel>.from(snapshot.budgets);
    _recurringRules = List<RecurringRuleModel>.from(snapshot.recurringRules);
    _themeMode = snapshot.themeMode;
    _isPrivacyMode = snapshot.privacyMode;
    _biometricLockEnabled = snapshot.biometricLockEnabled;
    _autoBackupEnabled = snapshot.autoBackupEnabled;

    if (_categoryFilter != null &&
        !_categories.any((c) => c.id == _categoryFilter)) {
      _categoryFilter = null;
    }
    if (_accountFilter != null &&
        !_accounts.any((a) => a.id == _accountFilter)) {
      _accountFilter = null;
    }

    await _processDueAutoRecurringRules();

    _isLoaded = true;
    _afterDataChanged();
    _safeNotify();
    return snapshot;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    _safeNotify();
    await _repository.saveThemeMode(mode);
    _scheduleAutoBackup();
  }

  Future<void> togglePrivacyMode() async {
    await setPrivacyMode(!_isPrivacyMode);
  }

  Future<void> setPrivacyMode(bool value) async {
    if (_isPrivacyMode == value) return;
    _isPrivacyMode = value;
    _safeNotify();
    await _repository.saveSetting(
      SqliteExpenseRepository.settingPrivacyMode,
      value ? '1' : '0',
    );
    unawaited(syncHomeWidget());
    _scheduleAutoBackup();
  }

  Future<void> setBiometricLockEnabled(bool value) async {
    _biometricLockEnabled = value;
    _safeNotify();
    await _repository.saveSetting(
      SqliteExpenseRepository.settingBiometricLock,
      value ? '1' : '0',
    );
    _scheduleAutoBackup();
  }

  Future<void> setAutoBackupEnabled(bool value) async {
    _autoBackupEnabled = value;
    _safeNotify();
    await _repository.saveSetting(
      SqliteExpenseRepository.settingAutoBackupEnabled,
      value ? '1' : '0',
    );
    if (value) {
      unawaited(runAutoBackupNow(silent: true));
    } else {
      _autoBackupTimer?.cancel();
    }
  }

  Future<void> setAutoBackupFolderUri(String? uri) async {
    _autoBackupFolderUri = (uri != null && uri.trim().isNotEmpty) ? uri : null;
    _safeNotify();
    await _repository.saveSetting(
      SqliteExpenseRepository.settingAutoBackupFolderUri,
      _autoBackupFolderUri,
    );
    if (_autoBackupFolderUri != null && _autoBackupEnabled) {
      unawaited(runAutoBackupNow(silent: true));
    }
  }

  Future<DateTime?> runAutoBackupNow({bool silent = false}) async {
    final jsonContent = exportBackupJson();
    final writtenAt = await autoBackupService.writeBackup(
      jsonContent: jsonContent,
      externalFolderUri: _autoBackupFolderUri,
      now: _clock(),
    );
    if (writtenAt != null) {
      _lastAutoBackupAt = writtenAt;
      await _repository.saveSetting(
        SqliteExpenseRepository.settingAutoBackupLastAt,
        writtenAt.toIso8601String(),
      );
      if (!silent || !_disposed) {
        _safeNotify();
      }
    }
    return writtenAt;
  }

  Future<ExpenseStoreSnapshot?> restoreLatestAutoBackup() async {
    final raw = await autoBackupService.readLatestBackup();
    if (raw == null || raw.trim().isEmpty) return null;
    return importBackupJson(raw);
  }

  @override
  void dispose() {
    _disposed = true;
    _autoBackupTimer?.cancel();
    if (_ownsRepository) {
      unawaited(_repository.close());
    }
    super.dispose();
  }
}
