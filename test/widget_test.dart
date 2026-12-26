import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/models/transaction_model.dart';
import 'package:expense_tracker/providers/expense_provider.dart';
import 'package:expense_tracker/utils/formatters.dart';
import 'package:expense_tracker/widgets/spending_chart.dart';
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

  testWidgets('renders empty home state with title and zero balance', (
    tester,
  ) async {
    await tester.pumpWidget(const ExpenseTrackerApp());
    await tester.pumpAndSettle();

    expect(find.text('Harcama Takibi'), findsOneWidget);
    expect(find.text(Formatters.currency(0)), findsNWidgets(3));
    expect(
      find.text('Henüz hiç işlem yok, + butonundan eklemeye başlayın.'),
      findsOneWidget,
    );
  });

  testWidgets('validates and adds a new transaction via bottom sheet', (
    tester,
  ) async {
    await tester.pumpWidget(const ExpenseTrackerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    // Boş form doğrulama mesajları görünmeli
    await tester.tap(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('Lütfen bir başlık girin'), findsOneWidget);
    expect(find.text('Geçerli bir tutar girin'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'İşlem Başlığı (Örn: Market)'),
      'Market',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Tutar (₺)'),
      '250,50',
    );
    await tester.tap(find.text('İşlemi Kaydet'));
    await tester.pumpAndSettle();

    // Kullanıcının girdiği 'Market' metni değiştirilmeden gösterilmeli
    expect(find.text('Market'), findsOneWidget);
    expect(find.text('1 Kayıt'), findsOneWidget);
    expect(find.text(Formatters.currency(250.5)), findsOneWidget);
    expect(find.text(Formatters.currency(-250.5)), findsNWidgets(2));
  });

  testWidgets('switches chart tab to SpendingChart and shows category legend', (
    tester,
  ) async {
    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();
    await provider.addTransaction(
      TransactionModel(
        id: 'exp-1',
        title: 'Öğle Yemeği',
        amount: 300,
        categoryId: '1',
        date: DateTime.now(),
        type: TransactionType.expense,
      ),
    );
    await provider.addTransaction(
      TransactionModel(
        id: 'exp-2',
        title: 'Elektrik Faturası',
        amount: 700,
        categoryId: '8',
        date: DateTime.now(),
        type: TransactionType.expense,
      ),
    );

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    expect(find.byType(SpendingChart), findsNothing);

    await tester.tap(find.text('Harcama Dağılımı'));
    await tester.pumpAndSettle();

    expect(find.byType(SpendingChart), findsOneWidget);
    expect(find.text('Toplam Gider'), findsOneWidget);
    expect(find.text('%70'), findsOneWidget);
    expect(find.text('%30'), findsOneWidget);
    expect(find.text('Fatura'), findsWidgets);
    expect(find.text('Gıda'), findsWidgets);
  });

  testWidgets('toggles theme mode between light and dark', (tester) async {
    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();
    await provider.setThemeMode(ThemeMode.light);

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Karanlık Tema'));
    await tester.pumpAndSettle();
    expect(provider.themeMode, ThemeMode.dark);

    await tester.tap(find.byTooltip('Aydınlık Tema'));
    await tester.pumpAndSettle();
    expect(provider.themeMode, ThemeMode.light);
  });

  testWidgets('search bar filters transactions by title and category', (
    tester,
  ) async {
    final provider = ExpenseProvider(autoLoad: false);
    await provider.loadData();
    await provider.addTransaction(
      TransactionModel(
        id: 't-1',
        title: 'Süpermarket',
        amount: 200,
        categoryId: '1',
        date: DateTime.now(),
        type: TransactionType.expense,
      ),
    );
    await provider.addTransaction(
      TransactionModel(
        id: 't-2',
        title: 'Metro Kart',
        amount: 150,
        categoryId: '2',
        date: DateTime.now(),
        type: TransactionType.expense,
      ),
    );

    await tester.pumpWidget(ExpenseTrackerApp(provider: provider));
    await tester.pumpAndSettle();

    expect(find.text('2 Kayıt'), findsOneWidget);

    final searchField = find.widgetWithText(
      TextField,
      'Başlık veya kategori ara...',
    );

    await tester.enterText(searchField, 'metro');
    await tester.pumpAndSettle();
    expect(find.text('1 Kayıt'), findsOneWidget);
    expect(find.text('Metro Kart'), findsOneWidget);
    expect(find.text('Süpermarket'), findsNothing);

    await tester.enterText(searchField, 'gıda');
    await tester.pumpAndSettle();
    expect(find.text('1 Kayıt'), findsOneWidget);
    expect(find.text('Süpermarket'), findsOneWidget);
    expect(find.text('Metro Kart'), findsNothing);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Temizle'));
    await tester.pumpAndSettle();
    expect(find.text('2 Kayıt'), findsOneWidget);
  });
}
