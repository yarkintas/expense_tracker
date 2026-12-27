import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/repositories/memory_expense_repository.dart';
import 'package:expense_tracker/theme/app_theme.dart';
import 'package:expense_tracker/utils/formatters.dart';
import 'package:expense_tracker/widgets/spending_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR', null);
  });

  ExpenseProvider createLoadedProvider({
    List<TransactionModel> transactions = const [],
    ThemeMode themeMode = ThemeMode.light,
  }) {
    final fixedNow = DateTime(2026, 12, 26);
    return ExpenseProvider(
      repository: MemoryExpenseRepository(
        initialTransactions: transactions,
        initialThemeMode: themeMode,
      ),
      autoLoad: false,
      initialMonth: fixedNow,
      clock: () => fixedNow,
    );
  }

  testWidgets('renders Forest Ledger empty state and 3-tab NavigationBar', (
    tester,
  ) async {
    expect(
      AppTheme.light.extension<AppPalette>()?.heroBackground,
      const Color(0xFF183A2F),
    );
    expect(
      AppTheme.dark.extension<AppPalette>()?.heroBackground,
      const Color(0xFF1A342B),
    );

    final provider = createLoadedProvider();
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    expect(find.text('Harcama Takibi'), findsOneWidget);
    expect(find.text('Özet'), findsOneWidget);
    expect(find.text('Bütçe'), findsOneWidget);
    expect(find.text('Yönetim'), findsOneWidget);
    expect(find.text('Nakit'), findsOneWidget);
    expect(find.text('Banka Hesabı'), findsOneWidget);
    expect(
      find.text('Henüz hiç işlem yok, + butonundan eklemeye başlayın.'),
      findsOneWidget,
    );
    expect(find.text('İşlem bulunamadı.'), findsNothing);
    expect(find.text('Son İşlemler'), findsNothing);
  });

  testWidgets('adds transaction with Turkish amount and note, edits and undoes delete', (
    tester,
  ) async {
    final provider = createLoadedProvider();
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton).first);
    await tester.pumpAndSettle();

    // Validation messages
    await tester.ensureVisible(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Lütfen bir başlık girin'), findsOneWidget);
    expect(find.text('Geçerli bir tutar girin'), findsOneWidget);

    await tester.ensureVisible(
      find.widgetWithText(TextFormField, 'İşlem Başlığı (Örn: Market)'),
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'İşlem Başlığı (Örn: Market)'),
      'Büyük Market',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tutar (₺)'),
      '1.250,50',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Not (İsteğe bağlı)'),
      'Aylık alışveriş',
    );
    await tester.ensureVisible(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -650),
    );
    await tester.pumpAndSettle();

    expect(find.text('Büyük Market'), findsOneWidget);
    expect(find.text('Aylık alışveriş'), findsOneWidget);
    expect(find.text('1 Kayıt'), findsOneWidget);

    // Tap to edit
    await tester.ensureVisible(find.text('Büyük Market'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Büyük Market'));
    await tester.pumpAndSettle();

    expect(find.text('İşlemi Düzenle'), findsOneWidget);
    expect(find.text('1250,50'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'İşlem Başlığı (Örn: Market)'),
      'Süpermarket',
    );
    await tester.ensureVisible(find.text('Güncelle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Güncelle'));
    await tester.pumpAndSettle();
    expect(find.text('Süpermarket'), findsOneWidget);

    // Swipe to delete & undo
    await tester.ensureVisible(find.text('Süpermarket'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Süpermarket'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('İşlem silindi'), findsOneWidget);
    expect(find.text('Süpermarket'), findsNothing);

    await tester.tap(find.text('Geri Al'));
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -650),
    );
    await tester.pumpAndSettle();
    expect(find.text('Süpermarket'), findsOneWidget);
  });

  testWidgets('calculator operator strip evaluates amount expression', (
    tester,
  ) async {
    final provider = createLoadedProvider();
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton).first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'İşlem Başlığı (Örn: Market)'),
      'Kahvaltı',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tutar (₺)'),
      '145+80',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('='));
    await tester.pumpAndSettle();
    expect(find.text('225'), findsOneWidget);

    await tester.ensureVisible(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();

    expect(provider.transactions.single.amount, 225);
  });

  testWidgets('privacy toggle masks displayed currency amounts', (tester) async {
    final provider = createLoadedProvider(
      transactions: [
        TransactionModel(
          id: 'p-1',
          title: 'Maaş',
          amount: 10000,
          categoryId: '6',
          date: DateTime(2026, 12, 1),
          type: TransactionType.income,
        ),
      ],
    );
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Tutarları Gizle'));
    await tester.pumpAndSettle();

    expect(provider.isPrivacyMode, isTrue);
    expect(find.text(Formatters.maskedCurrency), findsWidgets);
  });

  testWidgets('switches chart tab to SpendingChart and filters by legend tap', (
    tester,
  ) async {
    final provider = createLoadedProvider(
      transactions: [
        TransactionModel(
          id: 'exp-1',
          title: 'Öğle Yemeği',
          amount: 300,
          categoryId: '1',
          date: DateTime(2026, 12, 26),
          type: TransactionType.expense,
        ),
        TransactionModel(
          id: 'exp-2',
          title: 'Elektrik Faturası',
          amount: 700,
          categoryId: '8',
          date: DateTime(2026, 12, 25),
          type: TransactionType.expense,
        ),
      ],
    );
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    expect(find.byType(SpendingChart), findsNothing);
    await tester.tap(find.text('Harcama Dağılımı'));
    await tester.pumpAndSettle();

    expect(find.byType(SpendingChart), findsOneWidget);
    expect(find.text('%70'), findsOneWidget);
    expect(find.text('%30'), findsOneWidget);

    final faturaLegend = find.descendant(
      of: find.byType(SpendingChart),
      matching: find.text('Fatura'),
    );
    await tester.ensureVisible(faturaLegend);
    await tester.pumpAndSettle();
    await tester.tap(faturaLegend);
    await tester.pumpAndSettle();
    expect(provider.categoryFilter, '8');
    await tester.ensureVisible(find.text('1 Kayıt'));
    expect(find.text('1 Kayıt'), findsOneWidget);
  });

  testWidgets('Turkish date picker opens localized labels', (tester) async {
    final provider = createLoadedProvider();
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton).first);
    await tester.pumpAndSettle();

    final todayLabel = Formatters.date(DateTime(2026, 12, 26));
    await tester.ensureVisible(find.text(todayLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(todayLabel));
    await tester.pumpAndSettle();

    expect(find.text('Tarih seçin'), findsOneWidget);
    expect(find.text('İptal'), findsOneWidget);
    expect(find.text('Tamam'), findsOneWidget);
  });

  testWidgets('toggles theme mode via AppBar button and Management 3-way control', (
    tester,
  ) async {
    final provider = createLoadedProvider(themeMode: ThemeMode.light);
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Karanlık Tema'));
    await tester.pumpAndSettle();
    expect(provider.themeMode, ThemeMode.dark);

    await tester.tap(find.text('Yönetim'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sistem'));
    await tester.pumpAndSettle();
    expect(provider.themeMode, ThemeMode.system);
  });

  testWidgets('BudgetsScreen supports period switching, warning badge, and Undo delete', (
    tester,
  ) async {
    final provider = createLoadedProvider(
      transactions: [
        TransactionModel(
          id: 'exp-big',
          title: 'Alışveriş',
          amount: 850,
          categoryId: '5',
          date: DateTime(2026, 12, 20),
          type: TransactionType.expense,
        ),
      ],
    );
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bütçe'));
    await tester.pumpAndSettle();

    expect(find.text('Aralık 2026'), findsOneWidget);
    await tester.tap(find.text('Aylık Bütçe Belirle'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Aylık Limit (₺)'),
      '1000',
    );
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Uyarı (%85)'), findsOneWidget);

    await tester.tap(find.text('Kaldır'));
    await tester.pumpAndSettle();
    expect(find.text('Bütçe kaldırıldı'), findsOneWidget);
    await tester.tap(find.text('Geri Al'));
    await tester.pumpAndSettle();
    expect(find.text('Uyarı (%85)'), findsOneWidget);
  });

  testWidgets('ManagementScreen adds account, recurring rule, and custom category', (
    tester,
  ) async {
    final provider = createLoadedProvider();
    await provider.loadData();

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Yönetim'));
    await tester.pumpAndSettle();

    // Add account
    await tester.ensureVisible(find.text('Hesap Ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesap Ekle'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Hesap Adı (Örn: Ziraat Bankası)'),
      'Birikim',
    );
    await tester.ensureVisible(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.text('Hesap Ekle'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(FilledButton),
        matching: find.text('Hesap Ekle'),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.accounts.any((a) => a.name == 'Birikim'), isTrue);

    // Add recurring rule
    await tester.ensureVisible(find.text('Ekle').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ekle').first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Başlık (Örn: Kira, Maaş)'),
      'Spotify',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tutar (₺)'),
      '99,90',
    );
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Spotify'), findsOneWidget);

    // Add custom category
    await tester.ensureVisible(find.text('Yeni'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yeni'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kategori Adı'),
      'Evcil Hayvan',
    );
    await tester.ensureVisible(find.text('Kategori Ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kategori Ekle'));
    await tester.pumpAndSettle();
    expect(provider.categories.any((c) => c.name == 'Evcil Hayvan'), isTrue);
  });
}
