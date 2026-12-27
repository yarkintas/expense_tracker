import 'package:expense_tracker/models/budget_model.dart';
import 'package:expense_tracker/models/category_model.dart';
import 'package:expense_tracker/models/recurring_rule_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/repositories/expense_repository.dart';
import 'package:expense_tracker/services/backup_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('JSON v2 backup encodes and decodes complete snapshot losslessly', () {
    final snapshot = ExpenseStoreSnapshot(
      transactions: [
        TransactionModel(
          id: 'tx-1',
          title: 'Market Alışverişi',
          amount: 1250.75,
          categoryId: '1',
          date: DateTime(2026, 12, 20),
          type: TransactionType.expense,
          note: 'Haftalık gıda',
        ),
      ],
      categories: [
        ...defaultCategories,
        const CategoryModel(
          id: 'cat-1',
          name: 'Evcil Hayvan',
          iconKey: 'pets',
          colorValue: 0xFF0D9488,
          kind: CategoryKind.expense,
          sortOrder: 80,
        ),
      ],
      budgets: [
        BudgetModel.forCategory(monthlyLimit: 20000),
        BudgetModel.forCategory(categoryId: '1', monthlyLimit: 5000),
      ],
      recurringRules: [
        RecurringRuleModel(
          id: 'rec-1',
          title: 'Maaş',
          amount: 45000,
          categoryId: '6',
          type: TransactionType.income,
          dayOfMonth: 1,
          mode: RecurringMode.auto,
          lastAppliedYearMonth: '2026-12',
          createdAt: DateTime(2026, 11, 1),
        ),
      ],
      themeMode: ThemeMode.dark,
    );

    final encoded = BackupService.encodeBackupJson(snapshot);
    final decoded = BackupService.decodeBackupJson(encoded);

    expect(decoded.themeMode, ThemeMode.dark);
    expect(decoded.transactions.length, 1);
    expect(decoded.transactions.single.note, 'Haftalık gıda');
    expect(decoded.transactions.single.amount, 1250.75);
    expect(decoded.categories.any((c) => c.id == 'cat-1'), isTrue);
    expect(decoded.budgets.length, 2);
    expect(decoded.recurringRules.single.title, 'Maaş');
    expect(decoded.recurringRules.single.mode, RecurringMode.auto);
  });

  test('decodeBackupJson rejects invalid JSON and future schema versions', () {
    expect(
      () => BackupService.decodeBackupJson('{broken'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => BackupService.decodeBackupJson('{"schemaVersion": 99}'),
      throwsA(isA<FormatException>()),
    );
  });

  test('encodeTransactionsCsv outputs UTF-8 BOM, semicolon delimiter, and escaping', () {
    final csv = BackupService.encodeTransactionsCsv(
      [
        TransactionModel(
          id: 'tx-csv',
          title: 'Kitap; "Roman"',
          amount: 349.5,
          categoryId: '5',
          date: DateTime(2026, 12, 5),
          type: TransactionType.expense,
          note: 'Satır 1\nSatır 2',
        ),
      ],
      defaultCategories,
    );

    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('Tarih;Tür;Başlık;Kategori;Tutar;Not'));
    expect(csv, contains('05.12.2026;Gider;"Kitap; ""Roman""";Alışveriş;349,50;"Satır 1\nSatır 2"'));
  });
}
