import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import 'expense_repository.dart';

class SqliteExpenseRepository implements ExpenseRepository {
  static const int _schemaVersion = 1;
  static const String _dbFileName = 'expense_tracker.db';
  static const String _migratedKey = 'migrated_from_prefs';
  static const String _themeKey = 'theme';
  static const String _legacyTransactionsKey = 'transactions';

  final DatabaseFactory? _customFactory;
  final String? _customPath;
  final bool _migrateFromPrefs;
  Database? _db;

  SqliteExpenseRepository({
    DatabaseFactory? databaseFactory,
    String? databasePath,
    bool migrateFromPrefs = true,
  })  : _customFactory = databaseFactory,
        _customPath = databasePath,
        _migrateFromPrefs = migrateFromPrefs;

  Future<Database> _openDb() async {
    final existing = _db;
    if (existing != null && existing.isOpen) return existing;

    final factory = _customFactory ?? databaseFactory;
    final path = _customPath ?? p.join(await getDatabasesPath(), _dbFileName);

    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onCreate: (database, version) async {
          await _createSchema(database);
          await _seedDefaultCategories(database);
        },
      ),
    );
    _db = db;
    return db;
  }

  Future<void> _createSchema(Database db) async {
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
    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions (date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category_id ON transactions (category_id)',
    );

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
  }

  Future<void> _seedDefaultCategories(DatabaseExecutor db) async {
    for (final category in defaultCategories) {
      await db.insert(
        'categories',
        category.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<void> _maybeMigrateFromPrefs(Database db) async {
    if (!_migrateFromPrefs) return;

    final migratedRows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [_migratedKey],
      limit: 1,
    );
    if (migratedRows.isNotEmpty) return;

    final countResult =
        await db.rawQuery('SELECT COUNT(*) AS cnt FROM transactions');
    final existingCount = (countResult.first['cnt'] as int?) ?? 0;

    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } on Exception {
      prefs = null;
    }

    await db.transaction((txn) async {
      await _seedDefaultCategories(txn);

      final legacyPrefs = prefs;
      if (legacyPrefs != null && existingCount == 0) {
        final rawTx = legacyPrefs.getString(_legacyTransactionsKey);
        if (rawTx != null) {
          try {
            final decoded = jsonDecode(rawTx) as List<dynamic>;
            for (final item in decoded) {
              if (item is Map<String, dynamic>) {
                final tx = TransactionModel.fromJson(item);
                await txn.insert(
                  'transactions',
                  tx.toMap(),
                  conflictAlgorithm: ConflictAlgorithm.replace,
                );
              }
            }
          } on FormatException {
            // Ignore malformed legacy JSON gracefully.
          } on TypeError {
            // Ignore unexpected legacy JSON shape gracefully.
          }
        }

        final legacyTheme = legacyPrefs.getString(_themeKey);
        if (legacyTheme != null) {
          await txn.insert(
            'app_settings',
            {'key': _themeKey, 'value': legacyTheme},
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      await txn.insert(
        'app_settings',
        {'key': _migratedKey, 'value': '1'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<ExpenseStoreSnapshot> loadAll() async {
    final db = await _openDb();
    await _maybeMigrateFromPrefs(db);

    final txRows = await db.query('transactions', orderBy: 'date DESC');
    final catRows = await db.query(
      'categories',
      orderBy: 'kind ASC, sort_order ASC, name ASC',
    );
    final budgetRows = await db.query('budgets', orderBy: 'id ASC');
    final ruleRows =
        await db.query('recurring_rules', orderBy: 'created_at DESC');
    final themeRows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [_themeKey],
      limit: 1,
    );

    final categories = catRows.isEmpty
        ? List<CategoryModel>.from(defaultCategories)
        : catRows.map(CategoryModel.fromMap).toList();

    final themeStr =
        themeRows.isNotEmpty ? themeRows.first['value'] as String? : null;
    final themeMode = switch (themeStr) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };

    return ExpenseStoreSnapshot(
      transactions: txRows.map(TransactionModel.fromMap).toList(),
      categories: categories,
      budgets: budgetRows.map(BudgetModel.fromMap).toList(),
      recurringRules: ruleRows.map(RecurringRuleModel.fromMap).toList(),
      themeMode: themeMode,
    );
  }

  @override
  Future<void> upsertTransaction(TransactionModel transaction) async {
    final db = await _openDb();
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final db = await _openDb();
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> reassignCategory(
    String fromCategoryId,
    String toCategoryId,
  ) async {
    final db = await _openDb();
    await db.transaction((txn) async {
      await txn.update(
        'transactions',
        {'category_id': toCategoryId},
        where: 'category_id = ?',
        whereArgs: [fromCategoryId],
      );
      await txn.update(
        'recurring_rules',
        {'category_id': toCategoryId},
        where: 'category_id = ?',
        whereArgs: [fromCategoryId],
      );
    });
  }

  @override
  Future<void> upsertCategory(CategoryModel category) async {
    final db = await _openDb();
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteCategory(String id) async {
    final db = await _openDb();
    await db.transaction((txn) async {
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
      await txn.delete('budgets', where: 'category_id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<void> upsertBudget(BudgetModel budget) async {
    final db = await _openDb();
    await db.insert(
      'budgets',
      budget.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteBudget(String id) async {
    final db = await _openDb();
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> upsertRecurringRule(RecurringRuleModel rule) async {
    final db = await _openDb();
    await db.insert(
      'recurring_rules',
      rule.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteRecurringRule(String id) async {
    final db = await _openDb();
    await db.delete('recurring_rules', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    final db = await _openDb();
    final value = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await db.insert(
      'app_settings',
      {'key': _themeKey, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> replaceAll(ExpenseStoreSnapshot snapshot) async {
    final db = await _openDb();
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      await txn.delete('budgets');
      await txn.delete('recurring_rules');

      for (final category in snapshot.categories) {
        await txn.insert(
          'categories',
          category.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _seedDefaultCategories(txn);

      for (final tx in snapshot.transactions) {
        await txn.insert(
          'transactions',
          tx.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final budget in snapshot.budgets) {
        await txn.insert(
          'budgets',
          budget.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final rule in snapshot.recurringRules) {
        await txn.insert(
          'recurring_rules',
          rule.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      final themeStr = switch (snapshot.themeMode) {
        ThemeMode.dark => 'dark',
        ThemeMode.light => 'light',
        ThemeMode.system => 'system',
      };
      await txn.insert(
        'app_settings',
        {'key': _themeKey, 'value': themeStr},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {'key': _migratedKey, 'value': '1'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  @override
  Future<void> close() async {
    final db = _db;
    _db = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
