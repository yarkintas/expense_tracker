import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/account_model.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/add_transaction_bottom_sheet.dart';
import '../widgets/income_expense_bar_chart.dart';
import '../widgets/period_selector.dart';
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
    final provider = context.read<ExpenseProvider>();
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionBottomSheet(
        existingTransaction: existingTransaction,
        onInstallmentGroupDeleted: (removed) {
          if (removed.isEmpty) return;
          messenger
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text('${removed.length} taksit silindi'),
                action: SnackBarAction(
                  label: 'Geri Al',
                  onPressed: () => provider.restoreTransactions(removed),
                ),
              ),
            );
        },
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

  List<_ListEntry> _buildGroupedEntries(
    List<TransactionModel> transactions,
    DateTime now,
  ) {
    final entries = <_ListEntry>[];
    String? lastHeader;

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

    final isPrivacyMode = provider.isPrivacyMode;
    final periodTransactions = provider.periodTransactions;
    final filteredTransactions = provider.filteredTransactions;
    final groupedEntries =
        _buildGroupedEntries(filteredTransactions, provider.currentNow);
    final overallBudget = provider.overallBudget;
    final pendingOccurrences = provider.pendingManualOccurrences;
    final selectedMonth = provider.selectedMonth;
    final topCategory = provider.topExpenseCategory;

    final periodCatIds = periodTransactions
        .where((t) => !t.isTransfer)
        .map((t) => t.categoryId)
        .toSet();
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
            tooltip: isPrivacyMode ? 'Tutarları Göster' : 'Tutarları Gizle',
            color: isPrivacyMode ? palette.accent : palette.textSecondary,
            icon: Icon(
              isPrivacyMode
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
            ),
            onPressed: provider.togglePrivacyMode,
          ),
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
                PeriodSelector(
                  selectedMonth: selectedMonth,
                  fallbackMonth: provider.activeBudgetMonth,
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
                  isPrivacyMode: isPrivacyMode,
                ),
                const SizedBox(height: 14),
                _AccountsStrip(
                  accounts: provider.accounts,
                  selectedAccountId: provider.accountFilter,
                  isPrivacyMode: isPrivacyMode,
                  balanceFor: provider.balanceForAccount,
                  onAccountTap: provider.toggleAccountFilter,
                ),
                if (pendingOccurrences.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _PendingRecurringBanner(
                    items: pendingOccurrences,
                    isPrivacyMode: isPrivacyMode,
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
                    isPrivacyMode: isPrivacyMode,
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
                            referenceDate: provider.chartReferenceDate,
                            isPrivacyMode: isPrivacyMode,
                          )
                        else
                          SpendingChart(
                            transactions: periodTransactions,
                            categories: provider.categories,
                            selectedCategoryId: provider.categoryFilter,
                            isPrivacyMode: isPrivacyMode,
                            onCategoryTap: provider.toggleCategoryFilter,
                          ),
                        if (provider.periodExpense > 0) ...[
                          const SizedBox(height: 16),
                          Divider(height: 1, color: palette.border),
                          const SizedBox(height: 14),
                          _QuickStatsStrip(
                            dailyAverage: provider.dailyAverageExpense,
                            topCategory: topCategory,
                            isPrivacyMode: isPrivacyMode,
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
                      hintText: 'Başlık, kategori, hesap veya not ara...',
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
                    accountFilterName: provider.accountFilter != null
                        ? provider.resolveAccount(provider.accountFilter!).name
                        : null,
                    categories: filterCategories,
                    onTypeSelected: provider.setTypeFilter,
                    onCategorySelected: provider.toggleCategoryFilter,
                    onClearAccount: () => provider.setAccountFilter(null),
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
                        type: transaction.isTransfer
                            ? TransactionType.expense
                            : transaction.type,
                      );
                      final account =
                          provider.resolveAccount(transaction.accountId);
                      final toAccount = transaction.toAccountId != null
                          ? provider.resolveAccount(transaction.toAccountId!)
                          : null;
                      return TransactionItem(
                        transaction: transaction,
                        category: category,
                        account: account,
                        toAccount: toAccount,
                        isPrivacyMode: isPrivacyMode,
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

class _AccountsStrip extends StatelessWidget {
  final List<AccountModel> accounts;
  final String? selectedAccountId;
  final bool isPrivacyMode;
  final double Function(String accountId) balanceFor;
  final ValueChanged<String> onAccountTap;

  const _AccountsStrip({
    required this.accounts,
    required this.selectedAccountId,
    required this.isPrivacyMode,
    required this.balanceFor,
    required this.onAccountTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < accounts.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Builder(
              builder: (context) {
                final account = accounts[i];
                final isSelected = selectedAccountId == account.id;
                final balance = balanceFor(account.id);

                return Material(
                  color: isSelected
                      ? palette.accent.withValues(alpha: 0.12)
                      : palette.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isSelected ? palette.accent : palette.border,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: InkWell(
                    onTap: () => onAccountTap(account.id),
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: account.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              account.icon,
                              size: 16,
                              color: account.color,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                account.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? palette.accent
                                      : palette.textSecondary,
                                ),
                              ),
                              Text(
                                Formatters.currency(
                                  balance,
                                  masked: isPrivacyMode,
                                ),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: palette.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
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
  final bool isPrivacyMode;

  const _OverallBudgetStrip({
    required this.budget,
    required this.spent,
    required this.monthLabel,
    required this.isPrivacyMode,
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
    final warningText = isPrivacyMode
        ? 'Limitin %$percent kadarı kullanıldı'
        : ratio >= 1.0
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
                '${Formatters.currency(spent, masked: isPrivacyMode)} / ${Formatters.currency(budget.monthlyLimit, masked: isPrivacyMode)}',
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
  final List<PendingRecurringOccurrence> items;
  final bool isPrivacyMode;
  final Future<void> Function(String ruleId) onApply;
  final Future<void> Function(String ruleId) onSkip;

  const _PendingRecurringBanner({
    required this.items,
    required this.isPrivacyMode,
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
          for (final item in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.rule.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '${Formatters.currency(item.rule.amount, masked: isPrivacyMode)} · ${Formatters.date(item.dueDate)}${item.pendingCount > 1 ? ' (+${item.pendingCount - 1} bekleyen)' : ''}',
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
                    onPressed: () => onSkip(item.rule.id),
                    child: const Text('Atla'),
                  ),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: () => onApply(item.rule.id),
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
  final bool isPrivacyMode;

  const _QuickStatsStrip({
    required this.dailyAverage,
    required this.topCategory,
    required this.isPrivacyMode,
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
                Formatters.currency(dailyAverage, masked: isPrivacyMode),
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
                  '${top.category.name} · ${Formatters.currency(top.amount, masked: isPrivacyMode)}',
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
  final String? accountFilterName;
  final List<CategoryModel> categories;
  final ValueChanged<TransactionType?> onTypeSelected;
  final ValueChanged<String> onCategorySelected;
  final VoidCallback onClearAccount;
  final VoidCallback? onClearAll;

  const _QuickFilterRow({
    required this.typeFilter,
    required this.categoryFilter,
    required this.accountFilterName,
    required this.categories,
    required this.onTypeSelected,
    required this.onCategorySelected,
    required this.onClearAccount,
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
            selected: typeFilter == null &&
                categoryFilter == null &&
                accountFilterName == null,
            showCheckmark: false,
            onSelected: (_) {
              if (onClearAll != null) {
                onClearAll!();
              } else {
                onTypeSelected(null);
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
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Transfer'),
            selected: typeFilter == TransactionType.transfer,
            showCheckmark: false,
            onSelected: (_) => onTypeSelected(
              typeFilter == TransactionType.transfer
                  ? null
                  : TransactionType.transfer,
            ),
          ),
          if (accountFilterName != null) ...[
            const SizedBox(width: 8),
            InputChip(
              label: Text(accountFilterName!),
              avatar: const Icon(Icons.account_balance_wallet_outlined, size: 16),
              selected: true,
              showCheckmark: false,
              onDeleted: onClearAccount,
            ),
          ],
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
