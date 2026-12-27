import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import 'expense_repository.dart';

class SqliteExpenseRepository implements ExpenseRepository {
  static const int _schemaVersion = 2;
  static const String _dbFileName = 'expense_tracker.db';
  static const String _migratedKey = 'migrated_from_prefs';
  static const String _themeKey = 'theme';
  static const String _legacyTransactionsKey = 'transactions';

  static const String settingPrivacyMode = 'privacy_mode';
  static const String settingBiometricLock = 'biometric_lock';
  static const String settingAutoBackupEnabled = 'auto_backup_enabled';
  static const String settingAutoBackupFolderUri = 'auto_backup_folder_uri';
  static const String settingAutoBackupLastAt = 'auto_backup_last_at';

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
          await _seedDefaultAccounts(database);
        },
        onUpgrade: (database, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _upgradeV1ToV2(database);
          }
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
        recurring_rule_id TEXT,
        account_id TEXT NOT NULL DEFAULT 'acc_cash',
        to_account_id TEXT,
        installment_group_id TEXT,
        installment_index INTEGER,
        installment_total INTEGER
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transactions_date ON transactions (date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_category_id ON transactions (category_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_account_id ON transactions (account_id)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_installment_group_id ON transactions (installment_group_id)',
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
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        initial_balance REAL NOT NULL DEFAULT 0,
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
        frequency TEXT NOT NULL DEFAULT 'monthly',
        weekday INTEGER NOT NULL DEFAULT 1,
        month_of_year INTEGER NOT NULL DEFAULT 1,
        account_id TEXT NOT NULL DEFAULT 'acc_bank',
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

  Future<void> _upgradeV1ToV2(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        initial_balance REAL NOT NULL DEFAULT 0,
        is_default INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await _seedDefaultAccounts(db);

    await _addColumnIfMissing(
      db,
      'transactions',
      'account_id',
      "TEXT NOT NULL DEFAULT 'acc_cash'",
    );
    await _addColumnIfMissing(
      db,
      'transactions',
      'to_account_id',
      'TEXT',
    );
    await _addColumnIfMissing(
      db,
      'transactions',
      'installment_group_id',
      'TEXT',
    );
    await _addColumnIfMissing(
      db,
      'transactions',
      'installment_index',
      'INTEGER',
    );
    await _addColumnIfMissing(
      db,
      'transactions',
      'installment_total',
      'INTEGER',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transactions_account_id ON transactions (account_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_transactions_installment_group_id ON transactions (installment_group_id)',
    );

    await _addColumnIfMissing(
      db,
      'recurring_rules',
      'frequency',
      "TEXT NOT NULL DEFAULT 'monthly'",
    );
    await _addColumnIfMissing(
      db,
      'recurring_rules',
      'weekday',
      'INTEGER NOT NULL DEFAULT 1',
    );
    await _addColumnIfMissing(
      db,
      'recurring_rules',
      'month_of_year',
      'INTEGER NOT NULL DEFAULT 1',
    );
    await _addColumnIfMissing(
      db,
      'recurring_rules',
      'account_id',
      "TEXT NOT NULL DEFAULT 'acc_bank'",
    );
  }

  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String definition,
  ) async {
    final info = await db.rawQuery('PRAGMA table_info($table)');
    final exists = info.any((row) => row['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $definition');
    }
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

  Future<void> _seedDefaultAccounts(DatabaseExecutor db) async {
    for (final account in defaultAccounts) {
      await db.insert(
        'accounts',
        account.toMap(),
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
      await _seedDefaultAccounts(txn);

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

    final txRows = await db.query(
      'transactions',
      orderBy: 'date DESC, rowid DESC',
    );
    final catRows = await db.query(
      'categories',
      orderBy: 'kind ASC, sort_order ASC, name ASC',
    );
    final accountRows = await db.query(
      'accounts',
      orderBy: 'sort_order ASC, name ASC',
    );
    final budgetRows = await db.query('budgets', orderBy: 'id ASC');
    final ruleRows =
        await db.query('recurring_rules', orderBy: 'created_at DESC');
    final settingRows = await db.query('app_settings');

    final settings = <String, String>{
      for (final row in settingRows)
        row['key']! as String: row['value']! as String,
    };

    final categories = catRows.isEmpty
        ? List<CategoryModel>.from(defaultCategories)
        : catRows.map(CategoryModel.fromMap).toList();
    final accounts = accountRows.isEmpty
        ? List<AccountModel>.from(defaultAccounts)
        : accountRows.map(AccountModel.fromMap).toList();

    final themeMode = switch (settings[_themeKey]) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.system,
    };
    final privacyMode = settings[settingPrivacyMode] == '1';
    final biometricLockEnabled = settings[settingBiometricLock] == '1';
    final autoBackupEnabled = settings[settingAutoBackupEnabled] != '0';
    final autoBackupFolderUri = settings[settingAutoBackupFolderUri];
    final lastBackupRaw = settings[settingAutoBackupLastAt];
    final lastAutoBackupAt =
        lastBackupRaw != null ? DateTime.tryParse(lastBackupRaw) : null;

    return ExpenseStoreSnapshot(
      transactions: txRows.map(TransactionModel.fromMap).toList(),
      categories: categories,
      budgets: budgetRows.map(BudgetModel.fromMap).toList(),
      recurringRules: ruleRows.map(RecurringRuleModel.fromMap).toList(),
      themeMode: themeMode,
      accounts: accounts,
      privacyMode: privacyMode,
      biometricLockEnabled: biometricLockEnabled,
      autoBackupEnabled: autoBackupEnabled,
      autoBackupFolderUri: autoBackupFolderUri,
      lastAutoBackupAt: lastAutoBackupAt,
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
  Future<void> upsertTransactions(List<TransactionModel> transactions) async {
    if (transactions.isEmpty) return;
    final db = await _openDb();
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final tx in transactions) {
        batch.insert(
          'transactions',
          tx.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> deleteTransaction(String id) async {
    final db = await _openDb();
    await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteTransactionsByInstallmentGroup(String groupId) async {
    final db = await _openDb();
    await db.delete(
      'transactions',
      where: 'installment_group_id = ?',
      whereArgs: [groupId],
    );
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
  Future<void> upsertAccount(AccountModel account) async {
    final db = await _openDb();
    await db.insert(
      'accounts',
      account.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteAccount(String id) async {
    final db = await _openDb();
    await db.delete('accounts', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> reassignAccount(
    String fromAccountId,
    String toAccountId,
  ) async {
    final db = await _openDb();
    await db.transaction((txn) async {
      await txn.update(
        'transactions',
        {'account_id': toAccountId},
        where: 'account_id = ?',
        whereArgs: [fromAccountId],
      );
      await txn.update(
        'transactions',
        {'to_account_id': toAccountId},
        where: 'to_account_id = ?',
        whereArgs: [fromAccountId],
      );
      await txn.update(
        'recurring_rules',
        {'account_id': toAccountId},
        where: 'account_id = ?',
        whereArgs: [fromAccountId],
      );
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
    final value = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await saveSetting(_themeKey, value);
  }

  @override
  Future<void> saveSetting(String key, String? value) async {
    final db = await _openDb();
    if (value == null) {
      await db.delete('app_settings', where: 'key = ?', whereArgs: [key]);
    } else {
      await db.insert(
        'app_settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  @override
  Future<void> replaceAll(ExpenseStoreSnapshot snapshot) async {
    final db = await _openDb();
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      await txn.delete('accounts');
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

      for (final account in snapshot.accounts) {
        await txn.insert(
          'accounts',
          account.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await _seedDefaultAccounts(txn);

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
        {
          'key': settingPrivacyMode,
          'value': snapshot.privacyMode ? '1' : '0',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {
          'key': settingBiometricLock,
          'value': snapshot.biometricLockEnabled ? '1' : '0',
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.insert(
        'app_settings',
        {
          'key': settingAutoBackupEnabled,
          'value': snapshot.autoBackupEnabled ? '1' : '0',
        },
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
