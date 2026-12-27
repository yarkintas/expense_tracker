import 'package:expense_tracker/models/account_model.dart';
import 'package:expense_tracker/models/budget_model.dart';
import 'package:expense_tracker/models/category_model.dart';
import 'package:expense_tracker/models/recurring_rule_model.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/repositories/expense_repository.dart';
import 'package:expense_tracker/services/backup_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('JSON v3 backup encodes and decodes complete snapshot losslessly', () {
    final snapshot = ExpenseStoreSnapshot(
      transactions: [
        TransactionModel(
          id: 'tx-1',
          title: 'Market Alışverişi',
          amount: 1250.75,
          categoryId: '1',
          accountId: 'acc_card',
          date: DateTime(2026, 12, 20),
          type: TransactionType.expense,
          note: 'Haftalık gıda',
          installmentGroupId: 'grp-1',
          installmentIndex: 1,
          installmentTotal: 3,
        ),
        TransactionModel(
          id: 'tx-tr',
          title: 'Kart Ödemesi',
          amount: 500,
          categoryId: '7',
          accountId: 'acc_bank',
          toAccountId: 'acc_card',
          date: DateTime(2026, 12, 21),
          type: TransactionType.transfer,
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
      accounts: [
        ...defaultAccounts,
        const AccountModel(
          id: 'acc-sav',
          name: 'Birikim',
          kind: AccountKind.bank,
          iconKey: 'savings',
          colorValue: 0xFF0D9488,
          initialBalance: 10000,
          sortOrder: 40,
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
          accountId: 'acc_bank',
          frequency: RecurringFrequency.monthly,
          type: TransactionType.income,
          dayOfMonth: 1,
          mode: RecurringMode.auto,
          lastAppliedYearMonth: '2026-12',
          createdAt: DateTime(2026, 11, 1),
        ),
      ],
      themeMode: ThemeMode.dark,
      privacyMode: true,
      biometricLockEnabled: true,
      autoBackupEnabled: false,
    );

    final encoded = BackupService.encodeBackupJson(snapshot);
    final decoded = BackupService.decodeBackupJson(encoded);

    expect(decoded.themeMode, ThemeMode.dark);
    expect(decoded.privacyMode, isTrue);
    expect(decoded.biometricLockEnabled, isTrue);
    expect(decoded.autoBackupEnabled, isFalse);
    expect(decoded.accounts.any((a) => a.id == 'acc-sav'), isTrue);
    expect(decoded.transactions.length, 2);
    expect(
      decoded.transactions.firstWhere((t) => t.id == 'tx-1').installmentTotal,
      3,
    );
    expect(
      decoded.transactions.firstWhere((t) => t.id == 'tx-tr').isTransfer,
      isTrue,
    );
    expect(decoded.categories.any((c) => c.id == 'cat-1'), isTrue);
    expect(decoded.budgets.length, 2);
    expect(decoded.recurringRules.single.title, 'Maaş');
  });

  test('decodeBackupJson rejects invalid JSON, bad types, and future schema versions', () {
    expect(
      () => BackupService.decodeBackupJson('{broken'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => BackupService.decodeBackupJson('{"schemaVersion": 99}'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => BackupService.decodeBackupJson(
        '{"schemaVersion": 3, "transactions": [{"title": 123, "amount": "bad"}]}',
      ),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => BackupService.decodeBackupJson(
        '{"schemaVersion": 3, "transactions": [{"title": "Sıfır", "amount": 0, "categoryId": "1", "date": "2026-12-01", "type": "expense"}]}',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('decodeBackupJson accepts v2 backup and normalizes orphan IDs', () {
    final v2Raw = '''
    {
      "schemaVersion": 2,
      "themeMode": "light",
      "transactions": [
        {
          "id": "old-tx",
          "title": "Eski Harcama",
          "amount": 150,
          "categoryId": "missing-cat",
          "accountId": "missing-acc",
          "date": "2026-11-10T00:00:00.000",
          "type": "expense"
        }
      ]
    }
    ''';

    final decoded = BackupService.decodeBackupJson(v2Raw);
    expect(decoded.accounts.length, defaultAccounts.length);
    expect(decoded.transactions.single.categoryId, fallbackExpenseCategory.id);
    expect(decoded.transactions.single.accountId, defaultCashAccount.id);
  });

  test('encodeTransactionsCsv outputs UTF-8 BOM, semicolon delimiter, escaping, and Hesap column', () {
    final csv = BackupService.encodeTransactionsCsv(
      [
        TransactionModel(
          id: 'tx-csv',
          title: 'Kitap; "Roman"',
          amount: 349.5,
          categoryId: '5',
          accountId: defaultCardAccount.id,
          date: DateTime(2026, 12, 5),
          type: TransactionType.expense,
          note: 'Satır 1\nSatır 2',
        ),
        TransactionModel(
          id: 'tx-tr',
          title: 'Kart Ödemesi',
          amount: 1000,
          categoryId: '7',
          accountId: defaultBankAccount.id,
          toAccountId: defaultCardAccount.id,
          date: DateTime(2026, 12, 6),
          type: TransactionType.transfer,
        ),
      ],
      defaultCategories,
    );

    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('Tarih;Tür;Başlık;Kategori;Tutar;Not;Hesap'));
    expect(
      csv,
      contains(
        '05.12.2026;Gider;"Kitap; ""Roman""";Alışveriş;349,50;"Satır 1\nSatır 2";Kredi Kartı',
      ),
    );
    expect(
      csv,
      contains(
        '06.12.2026;Transfer;Kart Ödemesi;Hesap Transferi;1000,00;;Banka Hesabı -> Kredi Kartı',
      ),
    );
  });
}
