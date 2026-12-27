import 'dart:convert';
import 'package:expense_tracker/models/budget_model.dart';
import 'package:expense_tracker/models/category_model.dart';
import 'package:expense_tracker/models/recurring_rule_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/repositories/expense_repository.dart';
import 'package:expense_tracker/repositories/sqlite_expense_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  SqliteExpenseRepository createRepo({bool migrateFromPrefs = true}) {
    return SqliteExpenseRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: inMemoryDatabasePath,
      migrateFromPrefs: migrateFromPrefs,
    );
  }

  test('seeds default categories and performs full CRUD', () async {
    final repo = createRepo();
    addTearDown(repo.close);

    final initial = await repo.loadAll();
    expect(initial.categories.length, defaultCategories.length);
    expect(initial.transactions, isEmpty);
    expect(initial.budgets, isEmpty);
    expect(initial.recurringRules, isEmpty);

    final tx = TransactionModel(
      id: 'tx-1',
      title: 'Kira',
      amount: 15000,
      categoryId: '8',
      date: DateTime(2026, 12, 1),
      type: TransactionType.expense,
      note: 'Aralık kirası',
    );
    await repo.upsertTransaction(tx);

    final customCat = const CategoryModel(
      id: 'cat-pet',
      name: 'Evcil Hayvan',
      iconKey: 'pets',
      colorValue: 0xFFD97706,
      kind: CategoryKind.expense,
      sortOrder: 80,
    );
    await repo.upsertCategory(customCat);

    final budget = BudgetModel.forCategory(
      categoryId: 'cat-pet',
      monthlyLimit: 1200,
    );
    await repo.upsertBudget(budget);

    final rule = RecurringRuleModel(
      id: 'rule-1',
      title: 'İnternet',
      amount: 450,
      categoryId: 'cat-pet',
      type: TransactionType.expense,
      dayOfMonth: 15,
      mode: RecurringMode.auto,
      note: 'Fiber',
      createdAt: DateTime(2026, 12, 1),
    );
    await repo.upsertRecurringRule(rule);
    await repo.saveThemeMode(ThemeMode.dark);

    final loaded = await repo.loadAll();
    expect(loaded.transactions.single.note, 'Aralık kirası');
    expect(loaded.categories.any((c) => c.id == 'cat-pet'), isTrue);
    expect(loaded.budgets.single.monthlyLimit, 1200);
    expect(loaded.recurringRules.single.title, 'İnternet');
    expect(loaded.themeMode, ThemeMode.dark);

    // Move transaction & recurring rule to fallback and delete custom category.
    await repo.upsertTransaction(tx.copyWith(categoryId: 'cat-pet'));
    await repo.reassignCategory('cat-pet', fallbackExpenseCategory.id);
    await repo.deleteCategory('cat-pet');

    final afterDelete = await repo.loadAll();
    expect(afterDelete.categories.any((c) => c.id == 'cat-pet'), isFalse);
    expect(
      afterDelete.transactions.single.categoryId,
      fallbackExpenseCategory.id,
    );
    expect(
      afterDelete.recurringRules.single.categoryId,
      fallbackExpenseCategory.id,
    );
    expect(afterDelete.budgets, isEmpty);
  });

  test('migrates legacy SharedPreferences transactions and theme once', () async {
    final legacyTx = jsonEncode([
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
    SharedPreferences.setMockInitialValues({
      'transactions': legacyTx,
      'theme': 'dark',
    });

    final repo = createRepo(migrateFromPrefs: true);
    addTearDown(repo.close);

    final loaded = await repo.loadAll();
    expect(loaded.transactions.length, 1);
    expect(loaded.transactions.single.title, 'Eski Kayıt');
    expect(loaded.transactions.single.amount, 320);
    expect(loaded.themeMode, ThemeMode.dark);
  });

  test('ignores malformed legacy SharedPreferences JSON gracefully', () async {
    SharedPreferences.setMockInitialValues({
      'transactions': '{invalid-json',
      'theme': 'light',
    });

    final repo = createRepo(migrateFromPrefs: true);
    addTearDown(repo.close);

    final loaded = await repo.loadAll();
    expect(loaded.transactions, isEmpty);
    expect(loaded.themeMode, ThemeMode.light);
  });

  test('replaceAll atomically swaps all stored data', () async {
    final repo = createRepo();
    addTearDown(repo.close);

    await repo.upsertTransaction(
      TransactionModel(
        id: 'old-1',
        title: 'Eski',
        amount: 50,
        categoryId: '1',
        date: DateTime(2026, 1, 1),
        type: TransactionType.expense,
      ),
    );

    final replacement = ExpenseStoreSnapshot(
      transactions: [
        TransactionModel(
          id: 'new-1',
          title: 'Yeni',
          amount: 999,
          categoryId: '6',
          date: DateTime(2026, 12, 2),
          type: TransactionType.income,
        ),
      ],
      categories: defaultCategories,
      budgets: [BudgetModel.forCategory(monthlyLimit: 5000)],
      recurringRules: const [],
      themeMode: ThemeMode.dark,
    );

    await repo.replaceAll(replacement);
    final loaded = await repo.loadAll();
    expect(loaded.transactions.single.id, 'new-1');
    expect(loaded.budgets.single.monthlyLimit, 5000);
    expect(loaded.themeMode, ThemeMode.dark);
  });
}
