import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../models/transaction_model.dart';
import '../models/category_model.dart';

class ExpenseProvider with ChangeNotifier {
  List<TransactionModel> _transactions = [];
  List<CategoryModel> _categories = [];
  ThemeMode _themeMode = ThemeMode.system;

  String _globalCurrency = 'TRY';
  String _language = 'tr';
  Map<String, double> _exchangeRates = {'USD': 1.0, 'TRY': 1.0, 'EUR': 1.0, 'GBP': 1.0};
  DateTime? _lastRatesUpdate;
  bool _isFetchingRates = false;

  List<TransactionModel> get transactions => _transactions;
  List<CategoryModel> get categories => _categories;
  ThemeMode get themeMode => _themeMode;
  String get globalCurrency => _globalCurrency;
  String get language => _language;
  DateTime? get lastRatesUpdate => _lastRatesUpdate;
  bool get isFetchingRates => _isFetchingRates;

  // Helper: Amount converting function
  // API uses USD as base: value_in_target = (amount / source_rate) * target_rate
  double convert(double amount, String fromCurrency, String toCurrency) {
    if (fromCurrency == toCurrency) return amount;
    double fromRate = _exchangeRates[fromCurrency] ?? 1.0;
    double toRate = _exchangeRates[toCurrency] ?? 1.0;
    double converted = (amount / fromRate) * toRate;
    return double.parse(converted.toStringAsFixed(2));
  }

  double get totalIncome => _transactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (sum, t) => sum + convert(t.amount, t.currency, _globalCurrency));

  double get totalExpense => _transactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (sum, t) => sum + convert(t.amount, t.currency, _globalCurrency));

  double get balance => totalIncome - totalExpense;

  ExpenseProvider() {
    _loadData();
  }

  Future<bool> fetchExchangeRates({bool manual = false}) async {
    _isFetchingRates = true;
    notifyListeners();
    bool success = false;

    try {
      final response = await http.get(Uri.parse('https://api.exchangerate-api.com/v4/latest/USD'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final Map<String, dynamic> rates = data['rates'];
        
        _exchangeRates['USD'] = (rates['USD'] as num?)?.toDouble() ?? 1.0;
        _exchangeRates['TRY'] = (rates['TRY'] as num?)?.toDouble() ?? 1.0;
        _exchangeRates['EUR'] = (rates['EUR'] as num?)?.toDouble() ?? 1.0;
        _exchangeRates['GBP'] = (rates['GBP'] as num?)?.toDouble() ?? 1.0;
        
        _lastRatesUpdate = DateTime.now();
        await _saveRates();
        success = true;
      }
    } catch (e) {
      debugPrint("API Error: $e");
    } finally {
      _isFetchingRates = false;
      notifyListeners();
    }
    return success;
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();

    final txData = prefs.getString('transactions');
    if (txData != null) {
      Iterable decoded = jsonDecode(txData);
      _transactions = decoded.map((e) => TransactionModel.fromJson(e)).toList();
    }

    final catData = prefs.getString('categories');
    if (catData != null) {
      Iterable decoded = jsonDecode(catData);
      _categories = decoded.map((e) => CategoryModel.fromJson(e)).toList();
    } else {
      _categories = List.from(defaultCategories);
    }

    final themeData = prefs.getString('theme');
    if (themeData != null) {
      _themeMode = themeData == 'dark' ? ThemeMode.dark : themeData == 'light' ? ThemeMode.light : ThemeMode.system;
    }

    _globalCurrency = prefs.getString('globalCurrency') ?? 'TRY';
    _language = prefs.getString('language') ?? 'tr';

    final ratesData = prefs.getString('exchangeRates');
    if (ratesData != null) {
      _exchangeRates = Map<String, double>.from(jsonDecode(ratesData));
    }
    
    final lastUpdateData = prefs.getString('lastRatesUpdate');
    if (lastUpdateData != null) {
      _lastRatesUpdate = DateTime.parse(lastUpdateData);
    }

    // Always attempt update if starting fresh or if manual fetch not done recently, but don't block.
    fetchExchangeRates();

    notifyListeners();
  }

  Future<void> _saveRates() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('exchangeRates', jsonEncode(_exchangeRates));
    if (_lastRatesUpdate != null) {
      prefs.setString('lastRatesUpdate', _lastRatesUpdate!.toIso8601String());
    }
  }

  Future<void> _saveTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('transactions', jsonEncode(_transactions.map((t) => t.toJson()).toList()));
  }

  Future<void> _saveCategories() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('categories', jsonEncode(_categories.map((c) => c.toJson()).toList()));
  }

  Future<void> _saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    String themeStr = _themeMode == ThemeMode.dark ? 'dark' : _themeMode == ThemeMode.light ? 'light' : 'system';
    prefs.setString('theme', themeStr);
  }

  Future<void> setGlobalCurrency(String currency) async {
    _globalCurrency = currency;
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('globalCurrency', _globalCurrency);
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    prefs.setString('language', _language);
    notifyListeners();
  }

  void addTransaction(TransactionModel tx) {
    _transactions.insert(0, tx);
    _saveTransactions();
    notifyListeners();
  }

  void deleteTransaction(String id) {
    _transactions.removeWhere((t) => t.id == id);
    _saveTransactions();
    notifyListeners();
  }

  void addCategory(CategoryModel cat) {
    _categories.add(cat);
    _saveCategories();
    notifyListeners();
  }

  void deleteCategory(String id) {
    _categories.removeWhere((c) => c.id == id);
    _transactions.removeWhere((t) => t.categoryId == id);
    _saveCategories();
    _saveTransactions();
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _saveTheme();
    notifyListeners();
  }
}
