import 'package:expense_tracker/models/category_model.dart';
import 'package:expense_tracker/models/recurring_rule_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/repositories/memory_expense_repository.dart';
import 'package:expense_tracker/utils/formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR', null);
  });

  ExpenseProvider createProvider({
    DateTime? now,
    MemoryExpenseRepository? repository,
  }) {
    final fixedNow = now ?? DateTime(2026, 12, 26);
    return ExpenseProvider(
      repository: repository ?? MemoryExpenseRepository(),
      autoLoad: false,
      initialMonth: fixedNow,
      clock: () => fixedNow,
    );
  }

  group('Formatters', () {
    test('currency and date format in Turkish without time', () {
      final formattedCurrency = Formatters.currency(1250.5);
      expect(formattedCurrency, contains('₺'));
      expect(formattedCurrency, contains('1.250,50'));

      final formattedDate = Formatters.date(DateTime(2026, 12, 26, 14, 35));
      expect(formattedDate, isNot(contains(':')));
      expect(formattedDate, contains('2026'));
    });

    test('normalizeTurkish handles İ/i and I/ı accurately', () {
      expect(Formatters.normalizeTurkish('GIDA'), 'gıda');
      expect(Formatters.normalizeTurkish('İlaç'), 'ilaç');
      expect(Formatters.normalizeTurkish('Işık'), 'ışık');
      expect(Formatters.normalizeTurkish('İSTANBUL'), 'istanbul');
    });

    test('parseAmount accepts Turkish and dot formats and rejects invalid', () {
      expect(Formatters.parseAmount('250'), 250);
      expect(Formatters.parseAmount('250,50'), 250.5);
      expect(Formatters.parseAmount('250.50'), 250.5);
      expect(Formatters.parseAmount('1.250,50'), 1250.5);
      expect(Formatters.parseAmount('₺ 1.250,50'), 1250.5);
      expect(Formatters.parseAmount('1,250.50'), 1250.5);
      expect(Formatters.parseAmount('1.000.000'), 1000000);
      expect(Formatters.parseAmount('0'), isNull);
      expect(Formatters.parseAmount('-10'), isNull);
      expect(Formatters.parseAmount('abc'), isNull);
      expect(Formatters.parseAmount(''), isNull);
    });

    test('formatEditableAmount omits trailing .0 and uses comma decimals', () {
      expect(Formatters.formatEditableAmount(250), '250');
      expect(Formatters.formatEditableAmount(250.5), '250,50');
    });

    test('dayGroupHeader returns Bugün, Dün, or formatted date', () {
      final now = DateTime(2026, 12, 26);
      expect(Formatters.dayGroupHeader(DateTime(2026, 12, 26), now: now), 'Bugün');
      expect(Formatters.dayGroupHeader(DateTime(2026, 12, 25), now: now), 'Dün');
      expect(
        Formatters.dayGroupHeader(DateTime(2026, 12, 20), now: now),
        contains('2026'),
      );
    });
  });

  group('ExpenseProvider core & periods', () {
    test('adding, updating, deleting and restoring transactions', () async {
      final provider = createProvider();
      await provider.loadData();

      final salary = TransactionModel(
        id: 'tx-1',
        title: 'Maaş',
        amount: 25000,
        categoryId: '6',
        date: DateTime(2026, 12, 1),
        type: TransactionType.income,
      );
      final groceries = TransactionModel(
        id: 'tx-2',
        title: 'Market',
        amount: 1250.5,
        categoryId: '1',
        date: DateTime(2026, 12, 5),
        type: TransactionType.expense,
        note: 'Haftalık alışveriş',
      );
      await provider.addTransaction(salary);
      await provider.addTransaction(groceries);

      expect(provider.totalIncome, 25000);
      expect(provider.totalExpense, 1250.5);
      expect(provider.balance, 23749.5);
      expect(provider.transactions.first.id, 'tx-2');

      await provider.updateTransaction(
        groceries.copyWith(title: 'Akşam Yemeği', amount: 450, clearNote: true),
      );
      expect(provider.transactions.first.title, 'Akşam Yemeği');
      expect(provider.transactions.first.note, isNull);
      expect(provider.totalExpense, 450);

      final removed = await provider.deleteTransaction('tx-2');
      expect(removed?.id, 'tx-2');
      expect(provider.totalExpense, 0);

      await provider.restoreTransaction(removed!);
      expect(provider.totalExpense, 450);
    });

    test('period filtering, month comparison, daily average, and top category', () async {
      final provider = createProvider(now: DateTime(2026, 12, 10));
      await provider.loadData();

      await provider.addTransaction(
        TransactionModel(
          id: 'nov-exp',
          title: 'Kasım Gideri',
          amount: 1000,
          categoryId: '1',
          date: DateTime(2026, 11, 15),
          type: TransactionType.expense,
        ),
      );
      await provider.addTransaction(
        TransactionModel(
          id: 'dec-food',
          title: 'Market',
          amount: 600,
          categoryId: '1',
          date: DateTime(2026, 12, 3),
          type: TransactionType.expense,
        ),
      );
      await provider.addTransaction(
        TransactionModel(
          id: 'dec-bill',
          title: 'Elektrik',
          amount: 200,
          categoryId: '8',
          date: DateTime(2026, 12, 5),
          type: TransactionType.expense,
        ),
      );

      expect(provider.periodExpense, 800);
      expect(provider.previousMonthExpense, 1000);
      expect(provider.expenseChangePercent, closeTo(-20.0, 0.01));
      expect(provider.dailyAverageExpense, closeTo(80.0, 0.01));
      expect(provider.topExpenseCategory?.category.id, '1');
      expect(provider.topExpenseCategory?.amount, 600);

      provider.goToPreviousMonth();
      expect(provider.periodExpense, 1000);
      expect(provider.dailyAverageExpense, closeTo(1000 / 30, 0.01));

      provider.selectAllTime();
      expect(provider.periodExpense, 1800);
      expect(provider.expenseChangePercent, isNull);
    });

    test('Turkish search matches title, category, and note', () async {
      final provider = createProvider();
      await provider.loadData();

      await provider.addTransaction(
        TransactionModel(
          id: 't1',
          title: 'İlaç Alımı',
          amount: 200,
          categoryId: '4',
          date: DateTime(2026, 12, 10),
          type: TransactionType.expense,
          note: 'Eczane reçeteli',
        ),
      );
      await provider.addTransaction(
        TransactionModel(
          id: 't2',
          title: 'Süpermarket',
          amount: 500,
          categoryId: '1',
          date: DateTime(2026, 12, 12),
          type: TransactionType.expense,
        ),
      );

      provider.setSearchQuery('GIDA');
      expect(provider.filteredTransactions.map((e) => e.id), ['t2']);

      provider.setSearchQuery('ilaç');
      expect(provider.filteredTransactions.map((e) => e.id), ['t1']);

      provider.setSearchQuery('REÇETELİ');
      expect(provider.filteredTransactions.map((e) => e.id), ['t1']);
    });

    test('categories separate expense and income and safely reassign on delete', () async {
      final provider = createProvider();
      await provider.loadData();

      expect(
        provider
            .categoriesForType(TransactionType.expense)
            .every((c) => c.kind == CategoryKind.expense),
        isTrue,
      );
      expect(
        provider
            .categoriesForType(TransactionType.income)
            .every((c) => c.kind == CategoryKind.income),
        isTrue,
      );

      const custom = CategoryModel(
        id: 'cat-coffee',
        name: 'Kahve',
        iconKey: 'local_cafe',
        colorValue: 0xFFD97706,
        kind: CategoryKind.expense,
        sortOrder: 80,
      );
      await provider.addCategory(custom);
      await provider.addTransaction(
        TransactionModel(
          id: 'tx-coffee',
          title: 'Latte',
          amount: 120,
          categoryId: 'cat-coffee',
          date: DateTime(2026, 12, 10),
          type: TransactionType.expense,
        ),
      );
      await provider.setBudget(categoryId: 'cat-coffee', monthlyLimit: 500);

      // Protected fallback cannot be deleted.
      expect(await provider.deleteCategory(fallbackExpenseCategory.id), isFalse);

      // Custom category deletion moves transaction to Diğer & removes budget.
      expect(await provider.deleteCategory('cat-coffee'), isTrue);
      expect(
        provider.transactions.single.categoryId,
        fallbackExpenseCategory.id,
      );
      expect(provider.categoryBudgets, isEmpty);
    });

    test('recurring rules auto-apply idempotently and clamp day 31 in Feb', () async {
      final repo = MemoryExpenseRepository(
        initialRecurringRules: [
          RecurringRuleModel(
            id: 'auto-feb',
            title: 'Kira',
            amount: 12000,
            categoryId: '8',
            type: TransactionType.expense,
            dayOfMonth: 31,
            mode: RecurringMode.auto,
          ),
          RecurringRuleModel(
            id: 'manual-rule',
            title: 'Aidat',
            amount: 800,
            categoryId: '8',
            type: TransactionType.expense,
            dayOfMonth: 10,
            mode: RecurringMode.manual,
          ),
        ],
      );

      final provider = createProvider(
        now: DateTime(2026, 2, 28),
        repository: repo,
      );
      await provider.loadData();

      // Auto rule created once clamped to Feb 28.
      expect(provider.transactions.length, 1);
      expect(provider.transactions.single.date, DateTime(2026, 2, 28));

      // Re-running is idempotent.
      final createdAgain = await provider.processDueRecurringRules();
      expect(createdAgain, 0);
      expect(provider.transactions.length, 1);

      // Manual rule appears pending.
      expect(provider.pendingManualRecurringRules.length, 1);
      await provider.applyRecurringRuleNow('manual-rule');
      expect(provider.pendingManualRecurringRules, isEmpty);
      expect(provider.transactions.length, 2);
    });

    test('theme mode persists through repository', () async {
      final repo = MemoryExpenseRepository();
      final provider = createProvider(repository: repo);
      await provider.loadData();
      expect(provider.themeMode, ThemeMode.system);

      await provider.setThemeMode(ThemeMode.dark);
      final reloaded = createProvider(repository: repo);
      await reloaded.loadData();
      expect(reloaded.themeMode, ThemeMode.dark);
    });
  });
}
