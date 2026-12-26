import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../widgets/add_transaction_bottom_sheet.dart';
import '../widgets/income_expense_bar_chart.dart';
import '../widgets/spending_chart.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_item.dart';

enum _ChartTab { cashFlow, distribution }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  _ChartTab _selectedChartTab = _ChartTab.cashFlow;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openTransactionSheet({TransactionModel? existingTransaction}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionBottomSheet(
        existingTransaction: existingTransaction,
      ),
    );
  }

  Future<void> _handleDelete(TransactionModel transaction) async {
    final provider = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final removed = await provider.deleteTransaction(transaction.id);
    if (removed == null || !mounted) return;

    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('İşlem silindi'),
          action: SnackBarAction(
            label: 'Geri Al',
            onPressed: () {
              provider.addTransaction(removed);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final provider = context.watch<ExpenseProvider>();
    final isDark = theme.brightness == Brightness.dark;
    final query = _searchQuery.trim().toLowerCase();

    final filteredTransactions = provider.transactions.where((tx) {
      if (query.isEmpty) return true;
      final category = categoryById(tx.categoryId);
      return tx.title.toLowerCase().contains(query) ||
          category.name.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Harcama Takibi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: isDark ? 'Aydınlık Tema' : 'Karanlık Tema',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () {
              provider.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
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
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    'Henüz hiç işlem yok, + butonundan eklemeye başlayın.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentedButton<_ChartTab>(
                      segments: const [
                        ButtonSegment(
                          value: _ChartTab.cashFlow,
                          label: Text('Nakit Akışı'),
                        ),
                        ButtonSegment(
                          value: _ChartTab.distribution,
                          label: Text('Harcama Dağılımı'),
                        ),
                      ],
                      selected: {_selectedChartTab},
                      onSelectionChanged: (selection) {
                        setState(() => _selectedChartTab = selection.first);
                      },
                    ),
                    const SizedBox(height: 20),
                    if (_selectedChartTab == _ChartTab.cashFlow)
                      IncomeExpenseBarChart(
                        transactions: provider.transactions,
                      )
                    else
                      SpendingChart(
                        transactions: provider.transactions,
                        categories: provider.categories,
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                hintText: 'Başlık veya kategori ara...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Temizle',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: theme.cardColor,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Son İşlemler',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                Text(
                  '${filteredTransactions.length} Kayıt',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (filteredTransactions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'İşlem bulunamadı.',
                    style: TextStyle(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            else
              ...filteredTransactions.map((tx) {
                final category = categoryById(tx.categoryId);
                return TransactionItem(
                  transaction: tx,
                  category: category,
                  onTap: () => _openTransactionSheet(existingTransaction: tx),
                  onDelete: () => _handleDelete(tx),
                );
              }),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openTransactionSheet,
        backgroundColor: Colors.amber.shade800,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add, size: 32),
      ),
    );
  }
}
