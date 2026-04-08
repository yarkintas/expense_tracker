import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/expense_provider.dart';
import '../utils/translations.dart';
import '../widgets/summary_card.dart';
import '../widgets/income_expense_bar_chart.dart';
import '../widgets/transaction_item.dart';
import '../widgets/add_transaction_bottom_sheet.dart';
import '../widgets/settings_bottom_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final lang = provider.language;
    
    final filteredTransactions = provider.transactions
        .where((t) => t.title.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(Translations.t(lang, 'app_title'), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Colors.grey.shade800),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => const SettingsBottomSheet(),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SummaryCard(
              balance: provider.balance,
              income: provider.totalIncome,
              expense: provider.totalExpense,
            ),
            const SizedBox(height: 24),
            if (provider.transactions.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Text(
                    Translations.t(lang, 'no_transactions'),
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
              )
            else
              const IncomeExpenseBarChart(),
            const SizedBox(height: 24),
            // Arama Çubuğu
            TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: Translations.t(lang, 'search_hint'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Theme.of(context).cardColor,
              ),
            ),
            const SizedBox(height: 24),
            // İşlem Listesi
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Son İşlemler', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                Text('${filteredTransactions.length} Kayıt', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            const SizedBox(height: 12),
            if (filteredTransactions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: Text('İşlem bulunamadı.', style: TextStyle(color: Colors.grey))),
              )
            else
              ...filteredTransactions.map((tx) {
                final category = provider.categories.firstWhere((c) => c.id == tx.categoryId, orElse: () => provider.categories.last);
                return TransactionItem(transaction: tx, category: category);
              }),
            const SizedBox(height: 32),
            Center(
              child: Text(
                Translations.t(lang, 'last_update') + (provider.lastRatesUpdate != null ? DateFormat('dd MMM yyyy HH:mm', lang).format(provider.lastRatesUpdate!) : Translations.t(lang, 'not_updated')),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
            const SizedBox(height: 80), // FAB için boşluk
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (ctx) => const AddTransactionBottomSheet(),
          );
        },
        backgroundColor: Colors.amber.shade800,
        child: const Icon(Icons.add, color: Colors.white, size: 32),
      ),
    );
  }
}
