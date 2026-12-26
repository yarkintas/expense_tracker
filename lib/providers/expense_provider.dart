import 'dart:collection';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';

class ExpenseProvider with ChangeNotifier {
  static const String _transactionsKey = 'transactions';
  static const String _themeKey = 'theme';

  List<TransactionModel> _transactions = [];
  ThemeMode _themeMode = ThemeMode.system;
  bool _isLoaded = false;

  UnmodifiableListView<TransactionModel> get transactions =>
      UnmodifiableListView(_transactions);

  List<CategoryModel> get categories => defaultCategories;

  ThemeMode get themeMode => _themeMode;

  bool get isLoaded => _isLoaded;

  double get totalIncome => _transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get totalExpense => _transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0.0, (sum, t) => sum + t.amount);

  double get balance => totalIncome - totalExpense;

  ExpenseProvider({bool autoLoad = true}) {
    if (autoLoad) {
      loadData();
    }
  }

  Future<void> loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final txData = prefs.getString(_transactionsKey);
    if (txData != null) {
      try {
        final decoded = jsonDecode(txData) as List<dynamic>;
        _transactions = decoded
            .map((e) => TransactionModel.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.date.compareTo(a.date));
      } on FormatException {
        _transactions = [];
      } on TypeError {
        _transactions = [];
      }
    } else {
      _transactions = [];
    }

    final themeData = prefs.getString(_themeKey);
    _themeMode = switch (themeData) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };

    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _saveTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_transactions.map((t) => t.toJson()).toList());
    await prefs.setString(_transactionsKey, encoded);
  }

  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = switch (_themeMode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeKey, themeStr);
  }

  Future<void> addTransaction(TransactionModel tx) async {
    _transactions = [..._transactions, tx]
      ..sort((a, b) => b.date.compareTo(a.date));
    notifyListeners();
    await _saveTransactions();
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    final index = _transactions.indexWhere((t) => t.id == updated.id);
    if (index == -1) return;

    final copy = [..._transactions];
    copy[index] = updated;
    copy.sort((a, b) => b.date.compareTo(a.date));
    _transactions = copy;
    notifyListeners();
    await _saveTransactions();
  }

  Future<TransactionModel?> deleteTransaction(String id) async {
    final index = _transactions.indexWhere((t) => t.id == id);
    if (index == -1) return null;

    final removed = _transactions[index];
    _transactions = [..._transactions]..removeAt(index);
    notifyListeners();
    await _saveTransactions();
    return removed;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _saveTheme();
  }
}
