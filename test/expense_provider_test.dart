import 'package:expense_tracker/models/account_model.dart';
import 'package:expense_tracker/models/category_model.dart';
import 'package:expense_tracker/models/recurring_rule_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/repositories/memory_expense_repository.dart';
import 'package:expense_tracker/utils/amount_input_formatter.dart';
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

  group('Formatters & TurkishAmountInputFormatter', () {
    test('currency and date format in Turkish with masking support', () {
      final formattedCurrency = Formatters.currency(1250.5);
      expect(formattedCurrency, contains('₺'));
      expect(formattedCurrency, contains('1.250,50'));
      expect(Formatters.currency(1250.5, masked: true), '•••• ₺');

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

    test('parseAmount handles Turkish thousands, decimals, and expressions', () {
      expect(Formatters.parseAmount('250'), 250);
      expect(Formatters.parseAmount('250,50'), 250.5);
      expect(Formatters.parseAmount('250.50'), 250.5);
      expect(Formatters.parseAmount('0.125'), 0.125);
      expect(Formatters.parseAmount('1.250'), 1250);
      expect(Formatters.parseAmount('15.000'), 15000);
      expect(Formatters.parseAmount('1.250,50'), 1250.5);
      expect(Formatters.parseAmount('₺ 1.250,50'), 1250.5);
      expect(Formatters.parseAmount('1,250.50'), 1250.5);
      expect(Formatters.parseAmount('1.000.000'), 1000000);

      // Math expressions
      expect(Formatters.parseAmount('145+80'), 225);
      expect(Formatters.parseAmount('1.250+350'), 1600);
      expect(Formatters.parseAmount('500-120,50'), 379.5);
      expect(Formatters.parseAmount('3*45'), 135);
      expect(Formatters.parseAmount('3×45'), 135);
      expect(Formatters.parseAmount('900/3'), 300);
      expect(Formatters.parseAmount('900÷3'), 300);
      expect(Formatters.parseAmount('100+20*3'), 160);
      expect(Formatters.parseAmount('100/0'), isNull);
      expect(Formatters.parseAmount('100+'), isNull);
      expect(Formatters.hasMathOperator('145+80'), isTrue);
      expect(Formatters.hasMathOperator('-10'), isFalse);
      expect(Formatters.hasMathOperator('1.250'), isFalse);

      // Invalid values
      expect(Formatters.parseAmount('0'), isNull);
      expect(Formatters.parseAmount('-10'), isNull);
      expect(Formatters.parseAmount('abc'), isNull);
      expect(Formatters.parseAmount(''), isNull);
    });

    test('TurkishAmountInputFormatter formats thousands and preserves expressions', () {
      const formatter = TurkishAmountInputFormatter(allowExpressions: true);

      final grouped = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
          text: '12500',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(grouped.text, '12.500');
      expect(grouped.selection.baseOffset, 6);

      final withComma = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
          text: '1250,50',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(withComma.text, '1.250,50');

      final expr = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
          text: '145*3',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(expr.text, '145×3');

      final decimalDot = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
          text: '250.50',
          selection: TextSelection.collapsed(offset: 6),
        ),
      );
      expect(decimalDot.text, '250.50');
    });

    test('formatEditableAmount omits trailing .0 and uses comma decimals', () {
      expect(Formatters.formatEditableAmount(250), '250');
      expect(Formatters.formatEditableAmount(250.5), '250,50');
    });

    test('dayGroupHeader returns Yarın, Bugün, Dün, or formatted date', () {
      final now = DateTime(2026, 12, 26);
      expect(Formatters.dayGroupHeader(DateTime(2026, 12, 27), now: now), 'Yarın');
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

    test('period filtering, chartReferenceDate, comparison, average, top category', () async {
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
      expect(provider.chartReferenceDate, DateTime(2026, 12, 10));

      provider.goToPreviousMonth();
      expect(provider.periodExpense, 1000);
      expect(provider.dailyAverageExpense, closeTo(1000 / 30, 0.01));
      expect(provider.chartReferenceDate, DateTime(2026, 11, 30));

      provider.selectAllTime();
      expect(provider.periodExpense, 1800);
      expect(provider.expenseChangePercent, isNull);
      expect(provider.chartReferenceDate, DateTime(2026, 12, 10));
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

    test('accounts, transfers, and account deletion reassignment work cleanly', () async {
      final provider = createProvider();
      await provider.loadData();

      await provider.addAccount(
        const AccountModel(
          id: 'acc_sav',
          name: 'Birikim',
          kind: AccountKind.bank,
          iconKey: 'savings',
          colorValue: 0xFF0D9488,
          initialBalance: 1000,
          sortOrder: 40,
        ),
      );

      await provider.addTransaction(
        TransactionModel(
          id: 'inc-bank',
          title: 'Maaş',
          amount: 5000,
          categoryId: '6',
          accountId: defaultBankAccount.id,
          date: DateTime(2026, 12, 1),
          type: TransactionType.income,
        ),
      );
      await provider.addTransaction(
        TransactionModel(
          id: 'transfer-1',
          title: 'Kart Ödemesi',
          amount: 1200,
          categoryId: fallbackExpenseCategory.id,
          accountId: defaultBankAccount.id,
          toAccountId: 'acc_sav',
          date: DateTime(2026, 12, 5),
          type: TransactionType.transfer,
        ),
      );

      // Transfer updates account balances WITHOUT inflating income/expense/budget.
      expect(provider.totalIncome, 5000);
      expect(provider.totalExpense, 0);
      expect(provider.balanceForAccount(defaultBankAccount.id), 3800);
      expect(provider.balanceForAccount('acc_sav'), 2200);

      // Protected cash account cannot be deleted.
      expect(await provider.deleteAccount(defaultCashAccount.id), isFalse);

      // Deleting custom account reassigns its transfer target to cash.
      expect(await provider.deleteAccount('acc_sav'), isTrue);
      expect(provider.balanceForAccount(defaultCashAccount.id), 1200);
    });

    test('installments split kuruş accurately, clamp dates, and delete as group', () async {
      final provider = createProvider(now: DateTime(2026, 1, 31));
      await provider.loadData();

      final created = await provider.addInstallmentExpense(
        title: 'Telefon',
        amount: 1000,
        amountIsTotal: true,
        installmentCount: 3,
        categoryId: '5',
        accountId: defaultCardAccount.id,
        firstDate: DateTime(2026, 1, 31),
      );

      expect(created.length, 3);
      expect(created[0].amount, 333.34);
      expect(created[1].amount, 333.33);
      expect(created[2].amount, 333.33);
      expect(
        created.fold(0.0, (sum, tx) => sum + tx.amount),
        closeTo(1000.0, 0.001),
      );
      expect(created[0].date, DateTime(2026, 1, 31));
      expect(created[1].date, DateTime(2026, 2, 28));
      expect(created[2].date, DateTime(2026, 3, 31));

      final groupId = created.first.installmentGroupId!;
      final removed = await provider.deleteInstallmentGroup(groupId);
      expect(removed.length, 3);
      expect(provider.transactions, isEmpty);

      await provider.restoreTransactions(removed);
      expect(provider.transactions.length, 3);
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

      expect(await provider.deleteCategory(fallbackExpenseCategory.id), isFalse);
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

      expect(provider.transactions.length, 1);
      expect(provider.transactions.single.date, DateTime(2026, 2, 28));

      final createdAgain = await provider.processDueRecurringRules();
      expect(createdAgain, 0);
      expect(provider.transactions.length, 1);

      expect(provider.pendingManualRecurringRules.length, 1);
      await provider.applyRecurringRuleNow('manual-rule');
      expect(provider.pendingManualRecurringRules, isEmpty);
      expect(provider.transactions.length, 2);
    });

    test('recurring rules catch up missed months, weekly, and yearly periods', () async {
      final repo = MemoryExpenseRepository(
        initialRecurringRules: [
          RecurringRuleModel(
            id: 'missed-monthly',
            title: 'İnternet',
            amount: 500,
            categoryId: '8',
            type: TransactionType.expense,
            frequency: RecurringFrequency.monthly,
            dayOfMonth: 10,
            mode: RecurringMode.auto,
            lastAppliedYearMonth: '2026-09',
            createdAt: DateTime(2026, 1, 1),
          ),
          RecurringRuleModel(
            id: 'missed-weekly',
            title: 'Pazar',
            amount: 300,
            categoryId: '1',
            type: TransactionType.expense,
            frequency: RecurringFrequency.weekly,
            weekday: 1, // Monday
            mode: RecurringMode.auto,
            lastAppliedYearMonth: 'W-2026-12-07',
            createdAt: DateTime(2026, 1, 1),
          ),
          RecurringRuleModel(
            id: 'missed-yearly',
            title: 'Kasko',
            amount: 9000,
            categoryId: '2',
            type: TransactionType.expense,
            frequency: RecurringFrequency.yearly,
            monthOfYear: 3,
            dayOfMonth: 15,
            mode: RecurringMode.auto,
            lastAppliedYearMonth: 'Y-2024',
            createdAt: DateTime(2024, 1, 1),
          ),
        ],
      );

      final provider = createProvider(
        now: DateTime(2026, 12, 26),
        repository: repo,
      );
      await provider.loadData();

      final monthlyCount =
          provider.transactions.where((t) => t.title == 'İnternet').length;
      final weeklyCount =
          provider.transactions.where((t) => t.title == 'Pazar').length;
      final yearlyCount =
          provider.transactions.where((t) => t.title == 'Kasko').length;

      expect(monthlyCount, 3); // Oct, Nov, Dec
      expect(weeklyCount, 2); // Dec 14, Dec 21
      expect(yearlyCount, 2); // Mar 2025, Mar 2026
    });

    test('title suggestions, privacy mode, and undo for budget/rule work', () async {
      final repo = MemoryExpenseRepository();
      final provider = createProvider(repository: repo);
      await provider.loadData();

      await provider.addTransaction(
        TransactionModel(
          id: 's1',
          title: 'Migros',
          amount: 200,
          categoryId: '1',
          accountId: defaultCardAccount.id,
          date: DateTime(2026, 12, 1),
          type: TransactionType.expense,
        ),
      );
      await provider.addTransaction(
        TransactionModel(
          id: 's2',
          title: 'Migros',
          amount: 350,
          categoryId: '1',
          accountId: defaultCardAccount.id,
          date: DateTime(2026, 12, 5),
          type: TransactionType.expense,
        ),
      );
      final suggestions = provider.titleSuggestionsFor(TransactionType.expense);
      expect(suggestions.first.title, 'Migros');
      expect(suggestions.first.lastAmount, 350);

      await provider.togglePrivacyMode();
      expect(provider.isPrivacyMode, isTrue);

      await provider.setBudget(categoryId: '1', monthlyLimit: 2000);
      final removedBudget = await provider.deleteBudget('cat_1');
      expect(removedBudget, isNotNull);
      expect(provider.categoryBudgets, isEmpty);
      await provider.restoreBudget(removedBudget!);
      expect(provider.categoryBudgets.length, 1);

      final rule = RecurringRuleModel(
        id: 'r-undo',
        title: 'Netflix',
        amount: 299.99,
        categoryId: '3',
        type: TransactionType.expense,
        mode: RecurringMode.manual,
      );
      await provider.addRecurringRule(rule);
      final removedRule = await provider.deleteRecurringRule('r-undo');
      expect(provider.recurringRules, isEmpty);
      await provider.restoreRecurringRule(removedRule!);
      expect(provider.recurringRules.length, 1);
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
