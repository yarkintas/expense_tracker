import 'dart:convert';
import 'package:expense_tracker/models/account_model.dart';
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

  test('seeds default categories/accounts and performs full CRUD', () async {
    final repo = createRepo();
    addTearDown(repo.close);

    final initial = await repo.loadAll();
    expect(initial.categories.length, defaultCategories.length);
    expect(initial.accounts.length, defaultAccounts.length);
    expect(initial.transactions, isEmpty);
    expect(initial.budgets, isEmpty);
    expect(initial.recurringRules, isEmpty);

    const savingsAccount = AccountModel(
      id: 'acc_sav',
      name: 'Birikim',
      kind: AccountKind.bank,
      iconKey: 'savings',
      colorValue: 0xFF0D9488,
      initialBalance: 2500,
      sortOrder: 40,
    );
    await repo.upsertAccount(savingsAccount);

    final tx = TransactionModel(
      id: 'tx-1',
      title: 'Kira',
      amount: 15000,
      categoryId: '8',
      accountId: 'acc_sav',
      date: DateTime(2026, 12, 1),
      type: TransactionType.expense,
      note: 'Aralık kirası',
      installmentGroupId: 'grp-1',
      installmentIndex: 1,
      installmentTotal: 3,
    );
    await repo.upsertTransaction(tx);

    const customCat = CategoryModel(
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
      accountId: 'acc_sav',
      frequency: RecurringFrequency.yearly,
      monthOfYear: 5,
      type: TransactionType.expense,
      dayOfMonth: 15,
      mode: RecurringMode.auto,
      note: 'Fiber',
      createdAt: DateTime(2026, 12, 1),
    );
    await repo.upsertRecurringRule(rule);
    await repo.saveThemeMode(ThemeMode.dark);
    await repo.saveSetting(SqliteExpenseRepository.settingPrivacyMode, '1');

    final loaded = await repo.loadAll();
    expect(loaded.transactions.single.note, 'Aralık kirası');
    expect(loaded.transactions.single.installmentGroupId, 'grp-1');
    expect(loaded.transactions.single.accountId, 'acc_sav');
    expect(loaded.accounts.any((a) => a.id == 'acc_sav'), isTrue);
    expect(loaded.categories.any((c) => c.id == 'cat-pet'), isTrue);
    expect(loaded.budgets.single.monthlyLimit, 1200);
    expect(loaded.recurringRules.single.frequency, RecurringFrequency.yearly);
    expect(loaded.recurringRules.single.monthOfYear, 5);
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.privacyMode, isTrue);

    await repo.reassignAccount('acc_sav', defaultCashAccount.id);
    await repo.deleteAccount('acc_sav');
    await repo.upsertTransaction(
      tx.copyWith(categoryId: 'cat-pet', accountId: defaultCashAccount.id),
    );
    await repo.reassignCategory('cat-pet', fallbackExpenseCategory.id);
    await repo.deleteCategory('cat-pet');

    final afterDelete = await repo.loadAll();
    expect(afterDelete.accounts.any((a) => a.id == 'acc_sav'), isFalse);
    expect(afterDelete.categories.any((c) => c.id == 'cat-pet'), isFalse);
    expect(
      afterDelete.transactions.single.categoryId,
      fallbackExpenseCategory.id,
    );
    expect(afterDelete.transactions.single.accountId, defaultCashAccount.id);
    expect(
      afterDelete.recurringRules.single.accountId,
      defaultCashAccount.id,
    );
    expect(afterDelete.budgets, isEmpty);

    await repo.deleteTransactionsByInstallmentGroup('grp-1');
    final afterGroupDelete = await repo.loadAll();
    expect(afterGroupDelete.transactions, isEmpty);
  });

  test('upgrades v1 SQLite database to v2 without losing existing rows', () async {
    final dbPath = await databaseFactoryFfi.getDatabasesPath();
    final fullPath = '$dbPath/test_v1_upgrade.db';
    await databaseFactoryFfi.deleteDatabase(fullPath);

    final v1Db = await databaseFactoryFfi.openDatabase(
      fullPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE transactions (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              amount REAL NOT NULL,
              category_id TEXT NOT NULL,
              date TEXT NOT NULL,
              type TEXT NOT NULL,
              note TEXT,
              recurring_rule_id TEXT
            )
          ''');
          await db.execute('''
            CREATE TABLE categories (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              icon_key TEXT NOT NULL,
              color_value INTEGER NOT NULL,
              kind TEXT NOT NULL,
              is_default INTEGER NOT NULL DEFAULT 0,
              sort_order INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE budgets (
              id TEXT PRIMARY KEY,
              category_id TEXT,
              monthly_limit REAL NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE recurring_rules (
              id TEXT PRIMARY KEY,
              title TEXT NOT NULL,
              amount REAL NOT NULL,
              category_id TEXT NOT NULL,
              type TEXT NOT NULL,
              note TEXT,
              day_of_month INTEGER NOT NULL,
              mode TEXT NOT NULL,
              is_active INTEGER NOT NULL DEFAULT 1,
              last_applied_ym TEXT,
              created_at TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
          await db.insert('categories', fallbackExpenseCategory.toMap());
          await db.insert('transactions', {
            'id': 'v1-tx',
            'title': 'Eski V1 İşlem',
            'amount': 420.5,
            'category_id': '7',
            'date': '2026-11-15T10:00:00.000',
            'type': 'expense',
            'note': 'V1 not',
            'recurring_rule_id': null,
          });
          await db.insert('recurring_rules', {
            'id': 'v1-rule',
            'title': 'Eski Kira',
            'amount': 10000.0,
            'category_id': '7',
            'type': 'expense',
            'note': null,
            'day_of_month': 1,
            'mode': 'manual',
            'is_active': 1,
            'last_applied_ym': '2026-11',
            'created_at': '2026-10-01T00:00:00.000',
          });
        },
      ),
    );
    await v1Db.close();

    final repo = SqliteExpenseRepository(
      databaseFactory: databaseFactoryFfi,
      databasePath: fullPath,
      migrateFromPrefs: false,
    );
    addTearDown(() async {
      await repo.close();
      await databaseFactoryFfi.deleteDatabase(fullPath);
    });

    final loaded = await repo.loadAll();
    expect(loaded.accounts.length, defaultAccounts.length);
    expect(loaded.transactions.single.id, 'v1-tx');
    expect(loaded.transactions.single.accountId, defaultCashAccount.id);
    expect(loaded.recurringRules.single.id, 'v1-rule');
    expect(loaded.recurringRules.single.frequency, RecurringFrequency.monthly);
    expect(loaded.recurringRules.single.accountId, defaultBankAccount.id);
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

  test('replaceAll atomically swaps all stored data including accounts', () async {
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
      accounts: defaultAccounts,
      budgets: [BudgetModel.forCategory(monthlyLimit: 5000)],
      recurringRules: const [],
      themeMode: ThemeMode.dark,
      privacyMode: true,
    );

    await repo.replaceAll(replacement);
    final loaded = await repo.loadAll();
    expect(loaded.transactions.single.id, 'new-1');
    expect(loaded.budgets.single.monthlyLimit, 5000);
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.privacyMode, isTrue);
  });
}
