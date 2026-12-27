import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'providers/expense_provider.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR', null);
  runApp(const ExpenseTrackerApp());
}

class ExpenseTrackerApp extends StatelessWidget {
  final ExpenseProvider? provider;

  const ExpenseTrackerApp({super.key, this.provider});

  @override
  Widget build(BuildContext context) {
    final injectedProvider = provider;
    if (injectedProvider != null) {
      return ChangeNotifierProvider<ExpenseProvider>.value(
        value: injectedProvider,
        child: const _ExpenseTrackerView(),
      );
    }

    return ChangeNotifierProvider<ExpenseProvider>(
      create: (_) => ExpenseProvider(),
      child: const _ExpenseTrackerView(),
    );
  }
}

class _ExpenseTrackerView extends StatelessWidget {
  const _ExpenseTrackerView();

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ExpenseProvider>().themeMode;

    return MaterialApp(
      title: 'Harcama Takibi',
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const AppShell(),
    );
  }
}
