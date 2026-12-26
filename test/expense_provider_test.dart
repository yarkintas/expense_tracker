import 'dart:convert';
import 'package:expense_tracker/models/category_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR', null);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('adding income and expense updates totals and persists', () async {
    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();

    await provider.addTransaction(
      TransactionModel(
        id: 'tx-1',
        title: 'Maaş',
        amount: 25000,
        categoryId: '6',
        date: DateTime(2026, 12, 1),
        type: TransactionType.income,
      ),
    );
    await provider.addTransaction(
      TransactionModel(
        id: 'tx-2',
        title: 'Market',
        amount: 1250.5,
        categoryId: '1',
        date: DateTime(2026, 12, 5),
        type: TransactionType.expense,
      ),
    );

    expect(provider.totalIncome, 25000);
    expect(provider.totalExpense, 1250.5);
    expect(provider.balance, 23749.5);
    expect(provider.transactions.first.id, 'tx-2');

    final reloaded = ExpenseProvider(autoLoad: false);
    await reloaded.loadData();
    expect(reloaded.transactions.length, 2);
    expect(reloaded.balance, 23749.5);
    expect(reloaded.transactions.first.id, 'tx-2');
  });

  test('updateTransaction modifies entry, re-sorts, and updates totals', () async {
    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();

    final original = TransactionModel(
      id: 'tx-1',
      title: 'Kahve',
      amount: 100,
      categoryId: '1',
      date: DateTime(2026, 12, 1),
      type: TransactionType.expense,
    );
    await provider.addTransaction(original);

    await provider.updateTransaction(
      original.copyWith(
        title: 'Akşam Yemeği',
        amount: 450,
        categoryId: '8',
      ),
    );

    expect(provider.transactions.length, 1);
    expect(provider.transactions.first.title, 'Akşam Yemeği');
    expect(provider.transactions.first.categoryId, '8');
    expect(provider.totalExpense, 450);
    expect(provider.balance, -450);
  });

  test('deleteTransaction removes entry and supports undo restore', () async {
    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();

    final tx = TransactionModel(
      id: 'tx-undo',
      title: 'Otobüs',
      amount: 40,
      categoryId: '2',
      date: DateTime(2026, 12, 10),
      type: TransactionType.expense,
    );
    await provider.addTransaction(tx);

    final removed = await provider.deleteTransaction('tx-undo');
    expect(removed, isNotNull);
    expect(removed?.id, 'tx-undo');
    expect(provider.transactions, isEmpty);
    expect(provider.balance, 0);

    await provider.addTransaction(removed!);
    expect(provider.transactions.length, 1);
    expect(provider.totalExpense, 40);
  });

  test('loads legacy JSON containing currency field without error', () async {
    final legacyData = jsonEncode([
      {
        'id': 'legacy-1',
        'title': 'Eski Kayıt',
        'amount': 320,
        'categoryId': '1',
        'date': '2026-04-08T00:00:00.000',
        'type': 'expense',
        'currency': 'USD',
      },
    ]);
    SharedPreferences.setMockInitialValues({'transactions': legacyData});

    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();

    expect(provider.transactions.length, 1);
    expect(provider.transactions.first.title, 'Eski Kayıt');
    expect(provider.transactions.first.amount, 320);
    expect(provider.totalExpense, 320);
  });

  test('handles malformed JSON gracefully without crashing', () async {
    SharedPreferences.setMockInitialValues({'transactions': '{not-valid-json'});

    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();

    expect(provider.isLoaded, isTrue);
    expect(provider.transactions, isEmpty);
  });

  test('setThemeMode persists light and dark modes', () async {
    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();
    expect(provider.themeMode, ThemeMode.system);

    await provider.setThemeMode(ThemeMode.dark);
    expect(provider.themeMode, ThemeMode.dark);

    final reloadedDark = ExpenseProvider(autoLoad: false);
    await reloadedDark.loadData();
    expect(reloadedDark.themeMode, ThemeMode.dark);

    await reloadedDark.setThemeMode(ThemeMode.light);
    final reloadedLight = ExpenseProvider(autoLoad: false);
    await reloadedLight.loadData();
    expect(reloadedLight.themeMode, ThemeMode.light);
  });

  test('categoryById safely returns fallback for unknown ids', () {
    expect(categoryById('8').name, 'Fatura');
    expect(categoryById('non-existent').id, fallbackCategory.id);
    expect(categoryById('non-existent').name, 'Diğer');
  });

  test('Formatters output Turkish currency and date without time', () {
    final formattedCurrency = Formatters.currency(1250.5);
    expect(formattedCurrency, contains('₺'));
    expect(formattedCurrency, contains('1.250,50'));

    final formattedDate = Formatters.date(DateTime(2026, 12, 26, 14, 35));
    expect(formattedDate, isNot(contains(':')));
    expect(formattedDate, contains('2026'));
  });
}
