import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/recurring_rule_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/add_transaction_bottom_sheet.dart';
import '../widgets/income_expense_bar_chart.dart';
import '../widgets/spending_chart.dart';
import '../widgets/summary_card.dart';
import '../widgets/transaction_item.dart';

enum _ChartTab { cashFlow, distribution }

sealed class _ListEntry {
  const _ListEntry();
}

final class _DayHeaderEntry extends _ListEntry {
  final String label;
  const _DayHeaderEntry(this.label);
}

final class _TransactionEntry extends _ListEntry {
  final TransactionModel transaction;
  const _TransactionEntry(this.transaction);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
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
              provider.restoreTransaction(removed);
            },
          ),
        ),
      );
  }

  void _clearSearchAndFilters(ExpenseProvider provider) {
    _searchController.clear();
    provider.clearFilters();
  }

  List<_ListEntry> _buildGroupedEntries(List<TransactionModel> transactions) {
    final entries = <_ListEntry>[];
    String? lastHeader;
    final now = DateTime.now();

    for (final tx in transactions) {
      final header = Formatters.dayGroupHeader(tx.date, now: now);
      if (header != lastHeader) {
        entries.add(_DayHeaderEntry(header));
        lastHeader = header;
      }
      entries.add(_TransactionEntry(tx));
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final provider = context.watch<ExpenseProvider>();

    if (!provider.isLoaded) {
      return Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          title: const Text(
            'Harcama Takibi',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final periodTransactions = provider.periodTransactions;
    final filteredTransactions = provider.filteredTransactions;
    final groupedEntries = _buildGroupedEntries(filteredTransactions);
    final overallBudget = provider.overallBudget;
    final pendingRules = provider.pendingManualRecurringRules;
    final selectedMonth = provider.selectedMonth;
    final topCategory = provider.topExpenseCategory;

    // Categories appearing in current period (for quick filter chips).
    final periodCatIds = periodTransactions.map((t) => t.categoryId).toSet();
    final filterCategories = provider.categories
        .where(
          (c) =>
              periodCatIds.contains(c.id) || c.id == provider.categoryFilter,
        )
        .toList();

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: const Text(
          'Harcama Takibi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: isDark ? 'Aydınlık Tema' : 'Karanlık Tema',
            color: palette.textSecondary,
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () {
              provider.setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverList.list(
              children: [
                _PeriodSelector(
                  selectedMonth: selectedMonth,
                  onPrevious: provider.goToPreviousMonth,
                  onNext: provider.goToNextMonth,
                  onToggleAllTime: () {
                    if (selectedMonth == null) {
                      provider.selectCurrentMonth();
                    } else {
                      provider.selectAllTime();
                    }
                  },
                ),
                const SizedBox(height: 16),
                SummaryCard(
                  balance: provider.periodBalance,
                  income: provider.periodIncome,
                  expense: provider.periodExpense,
                  label: selectedMonth == null
                      ? 'Toplam Bakiye'
                      : 'Dönem Bakiyesi',
                  expenseChangePercent: provider.expenseChangePercent,
                ),
                if (pendingRules.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _PendingRecurringBanner(
                    rules: pendingRules,
                    onApply: (ruleId) async {
                      await provider.applyRecurringRuleNow(ruleId);
                    },
                    onSkip: (ruleId) async {
                      await provider.skipRecurringRuleForCurrentMonth(ruleId);
                    },
                  ),
                ],
                if (overallBudget != null) ...[
                  const SizedBox(height: 16),
                  _OverallBudgetStrip(
                    budget: overallBudget,
                    spent: provider.spentForBudget(overallBudget),
                    monthLabel: Formatters.monthYear(provider.activeBudgetMonth),
                  ),
                ],
                const SizedBox(height: 20),
                if (periodTransactions.isEmpty)
                  _EmptyStateCard(
                    hasAnyTransactions: provider.transactions.isNotEmpty,
                    onShowAllTime: provider.transactions.isNotEmpty
                        ? provider.selectAllTime
                        : null,
                  )
                else ...[
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: palette.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: palette.border),
                      boxShadow: isDark
                          ? null
                          : [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SegmentedButton<_ChartTab>(
                          showSelectedIcon: false,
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
                            transactions: periodTransactions,
                            categories: provider.categories,
                            selectedCategoryId: provider.categoryFilter,
                            onCategoryTap: provider.toggleCategoryFilter,
                          ),
                        if (provider.periodExpense > 0) ...[
                          const SizedBox(height: 16),
                          Divider(height: 1, color: palette.border),
                          const SizedBox(height: 14),
                          _QuickStatsStrip(
                            dailyAverage: provider.dailyAverageExpense,
                            topCategory: topCategory,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _searchController,
                    onChanged: provider.setSearchQuery,
                    decoration: InputDecoration(
                      hintText: 'Başlık, kategori veya not ara...',
                      hintStyle: TextStyle(color: palette.textMuted),
                      prefixIcon: Icon(Icons.search, color: palette.textMuted),
                      suffixIcon: provider.searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Temizle',
                              icon: Icon(Icons.clear, color: palette.textMuted),
                              onPressed: () {
                                _searchController.clear();
                                provider.setSearchQuery('');
                              },
                            )
                          : null,
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: palette.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide:
                            BorderSide(color: palette.accent, width: 1.5),
                      ),
                      filled: true,
                      fillColor: palette.card,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _QuickFilterRow(
                    typeFilter: provider.typeFilter,
                    categoryFilter: provider.categoryFilter,
                    categories: filterCategories,
                    onTypeSelected: provider.setTypeFilter,
                    onCategorySelected: provider.toggleCategoryFilter,
                    onClearAll: provider.hasActiveFilters
                        ? () => _clearSearchAndFilters(provider)
                        : null,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Son İşlemler',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: palette.textPrimary,
                        ),
                      ),
                      Text(
                        '${filteredTransactions.length} Kayıt',
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          if (periodTransactions.isNotEmpty && filteredTransactions.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    Text(
                      'İşlem bulunamadı.',
                      style: TextStyle(color: palette.textMuted),
                    ),
                    if (provider.hasActiveFilters) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => _clearSearchAndFilters(provider),
                        child: const Text('Filtreleri Temizle'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else if (periodTransactions.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.builder(
                itemCount: groupedEntries.length,
                itemBuilder: (context, index) {
                  final entry = groupedEntries[index];
                  switch (entry) {
                    case _DayHeaderEntry(:final label):
                      return Padding(
                        padding: EdgeInsets.only(
                          top: index == 0 ? 4 : 12,
                          bottom: 8,
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.textMuted,
                          ),
                        ),
                      );
                    case _TransactionEntry(:final transaction):
                      final category = provider.resolveCategory(
                        transaction.categoryId,
                        type: transaction.type,
                      );
                      return TransactionItem(
                        transaction: transaction,
                        category: category,
                        onTap: () => _openTransactionSheet(
                          existingTransaction: transaction,
                        ),
                        onDelete: () => _handleDelete(transaction),
                      );
                  }
                },
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 92)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'home_fab',
        onPressed: _openTransactionSheet,
        child: const Icon(Icons.add, size: 32),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final DateTime? selectedMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggleAllTime;

  const _PeriodSelector({
    required this.selectedMonth,
    required this.onPrevious,
    required this.onNext,
    required this.onToggleAllTime,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final month = selectedMonth;
    final isAllTime = month == null;
    final label = isAllTime ? 'Tüm Zamanlar' : Formatters.monthYear(month);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Önceki Ay',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.chevron_left, color: palette.textSecondary),
            onPressed: onPrevious,
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: palette.textPrimary,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sonraki Ay',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.chevron_right, color: palette.textSecondary),
            onPressed: onNext,
          ),
          const SizedBox(width: 4),
          FilterChip(
            label: Text(isAllTime ? 'Bu Ay' : 'Tümü'),
            selected: isAllTime,
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            onSelected: (_) => onToggleAllTime(),
          ),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  final bool hasAnyTransactions;
  final VoidCallback? onShowAllTime;

  const _EmptyStateCard({
    required this.hasAnyTransactions,
    this.onShowAllTime,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.account_balance_wallet_outlined,
              color: palette.accent,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            hasAnyTransactions
                ? 'Bu dönemde kayıt bulunmuyor.'
                : 'Henüz hiç işlem yok, + butonundan eklemeye başlayın.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          if (hasAnyTransactions && onShowAllTime != null) ...[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onShowAllTime,
              child: const Text('Tüm Zamanları Göster'),
            ),
          ],
        ],
      ),
    );
  }
}

class _OverallBudgetStrip extends StatelessWidget {
  final BudgetModel budget;
  final double spent;
  final String monthLabel;

  const _OverallBudgetStrip({
    required this.budget,
    required this.spent,
    required this.monthLabel,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ratio = budget.monthlyLimit > 0 ? spent / budget.monthlyLimit : 0.0;
    final clamped = ratio.clamp(0.0, 1.0);
    final percent = (ratio * 100).round();

    final statusColor = ratio >= 1.0
        ? palette.expense
        : ratio >= 0.8
            ? palette.warning
            : palette.accent;
    final warningText = ratio >= 1.0
        ? 'Bütçe ${Formatters.currency(spent - budget.monthlyLimit)} aşıldı'
        : ratio >= 0.8
            ? 'Limitin %$percent kadarı kullanıldı'
            : 'Kalan: ${Formatters.currency(budget.monthlyLimit - spent)}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: ratio >= 0.8
              ? statusColor.withValues(alpha: 0.45)
              : palette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.track_changes, size: 18, color: statusColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$monthLabel Bütçesi',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              Text(
                '${Formatters.currency(spent)} / ${Formatters.currency(budget.monthlyLimit)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: clamped,
              minHeight: 7,
              backgroundColor: palette.raised,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            warningText,
            style: TextStyle(
              fontSize: 12,
              fontWeight: ratio >= 0.8 ? FontWeight.w600 : FontWeight.normal,
              color: ratio >= 0.8 ? statusColor : palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PendingRecurringBanner extends StatelessWidget {
  final List<RecurringRuleModel> rules;
  final Future<void> Function(String ruleId) onApply;
  final Future<void> Function(String ruleId) onSkip;

  const _PendingRecurringBanner({
    required this.rules,
    required this.onApply,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.repeat, size: 18, color: palette.accent),
              const SizedBox(width: 8),
              Text(
                'Onay Bekleyen Sabit İşlemler',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final rule in rules)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rule.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${Formatters.currency(rule.amount)} · Her ayın ${rule.dayOfMonth}. günü',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => onSkip(rule.id),
                    child: const Text('Atla'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: () => onApply(rule.id),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('Ekle'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickStatsStrip extends StatelessWidget {
  final double dailyAverage;
  final ({CategoryModel category, double amount})? topCategory;

  const _QuickStatsStrip({
    required this.dailyAverage,
    required this.topCategory,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final top = topCategory;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Günlük Ort. Gider',
                style: TextStyle(fontSize: 11, color: palette.textMuted),
              ),
              const SizedBox(height: 2),
              Text(
                Formatters.currency(dailyAverage),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        if (top != null) ...[
          Container(width: 1, height: 32, color: palette.border),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'En Çok Harcanan',
                  style: TextStyle(fontSize: 11, color: palette.textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  '${top.category.name} · ${Formatters.currency(top.amount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickFilterRow extends StatelessWidget {
  final TransactionType? typeFilter;
  final String? categoryFilter;
  final List<CategoryModel> categories;
  final ValueChanged<TransactionType?> onTypeSelected;
  final ValueChanged<String> onCategorySelected;
  final VoidCallback? onClearAll;

  const _QuickFilterRow({
    required this.typeFilter,
    required this.categoryFilter,
    required this.categories,
    required this.onTypeSelected,
    required this.onCategorySelected,
    this.onClearAll,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ChoiceChip(
            label: const Text('Tümü'),
            selected: typeFilter == null && categoryFilter == null,
            showCheckmark: false,
            onSelected: (_) {
              onTypeSelected(null);
              if (categoryFilter != null && onClearAll != null) {
                onClearAll!();
              }
            },
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Gider'),
            selected: typeFilter == TransactionType.expense,
            showCheckmark: false,
            onSelected: (_) => onTypeSelected(
              typeFilter == TransactionType.expense
                  ? null
                  : TransactionType.expense,
            ),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Gelir'),
            selected: typeFilter == TransactionType.income,
            showCheckmark: false,
            onSelected: (_) => onTypeSelected(
              typeFilter == TransactionType.income
                  ? null
                  : TransactionType.income,
            ),
          ),
          for (final category in categories) ...[
            const SizedBox(width: 8),
            FilterChip(
              label: Text(category.name),
              selected: categoryFilter == category.id,
              showCheckmark: false,
              avatar: Icon(category.icon, size: 16, color: category.color),
              onSelected: (_) => onCategorySelected(category.id),
            ),
          ],
          if (onClearAll != null) ...[
            const SizedBox(width: 8),
            ActionChip(
              label: const Text('Sıfırla'),
              avatar: const Icon(Icons.close, size: 16),
              onPressed: onClearAll,
            ),
          ],
        ],
      ),
    );
  }
}
