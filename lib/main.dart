import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'providers/expense_provider.dart';
import 'screens/home_screen.dart';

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

    const seedColor = Color(0xFFFF8F00);
    final lightScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.light,
    );
    final darkScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: Brightness.dark,
    );

    return MaterialApp(
      title: 'Harcama Takibi',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: lightScheme,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        cardColor: Colors.white,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: darkScheme,
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardColor: const Color(0xFF1E1E1E),
      ),
      home: const HomeScreen(),
    );
  }
}
