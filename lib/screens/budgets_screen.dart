import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../providers/expense_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/budget_bottom_sheet.dart';
import '../widgets/period_selector.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  void _openBudgetSheet(
    BuildContext context, {
    BudgetModel? existingBudget,
    bool forceOverall = false,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BudgetBottomSheet(
        existingBudget: existingBudget,
        forceOverall: forceOverall,
      ),
    );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    ExpenseProvider provider,
    BudgetModel budget,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final removed = await provider.deleteBudget(budget.id);
    if (removed == null || !context.mounted) return;
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Bütçe kaldırıldı'),
          action: SnackBarAction(
            label: 'Geri Al',
            onPressed: () => provider.restoreBudget(removed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final provider = context.watch<ExpenseProvider>();
    final overallBudget = provider.overallBudget;
    final categoryBudgets = provider.categoryBudgets;
    final isPrivacyMode = provider.isPrivacyMode;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: const Text(
          'Bütçe Limitleri',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
        children: [
          PeriodSelector(
            selectedMonth: provider.activeBudgetMonth,
            fallbackMonth: provider.activeBudgetMonth,
            onPrevious: provider.goToPreviousMonth,
            onNext: provider.goToNextMonth,
            showAllTimeToggle: false,
          ),
          const SizedBox(height: 16),
          if (overallBudget != null)
            _BudgetCard(
              title: 'Aylık Toplam Bütçe',
              icon: Icons.account_balance_wallet_outlined,
              iconColor: palette.accent,
              budget: overallBudget,
              spent: provider.spentForBudget(overallBudget),
              isPrivacyMode: isPrivacyMode,
              onEdit: () =>
                  _openBudgetSheet(context, existingBudget: overallBudget),
              onDelete: () => _deleteWithUndo(context, provider, overallBudget),
            )
          else
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Aylık Toplam Bütçe',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Bu ay için harcama limiti belirleyip %80 ve %100 uyarıları alabilirsiniz.',
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: () =>
                        _openBudgetSheet(context, forceOverall: true),
                    icon: const Icon(Icons.add),
                    label: const Text('Aylık Bütçe Belirle'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kategori Bütçeleri',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: palette.textPrimary,
                ),
              ),
              TextButton.icon(
                onPressed: () => _openBudgetSheet(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Ekle'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (categoryBudgets.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: palette.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: palette.border),
              ),
              child: Text(
                'Henüz kategori bazlı bütçe tanımlanmadı.',
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textMuted),
              ),
            )
          else
            for (final budget in categoryBudgets) ...[
              Builder(
                builder: (context) {
                  final CategoryModel category = provider.resolveCategory(
                    budget.categoryId!,
                    type: TransactionType.expense,
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _BudgetCard(
                      title: category.name,
                      icon: category.icon,
                      iconColor: category.color,
                      budget: budget,
                      spent: provider.spentForBudget(budget),
                      isPrivacyMode: isPrivacyMode,
                      onEdit: () =>
                          _openBudgetSheet(context, existingBudget: budget),
                      onDelete: () =>
                          _deleteWithUndo(context, provider, budget),
                    ),
                  );
                },
              ),
            ],
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'budgets_fab',
        onPressed: () => _openBudgetSheet(context),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final BudgetModel budget;
  final double spent;
  final bool isPrivacyMode;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BudgetCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.budget,
    required this.spent,
    required this.isPrivacyMode,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final ratio = budget.monthlyLimit > 0 ? spent / budget.monthlyLimit : 0.0;
    final clamped = ratio.clamp(0.0, 1.0);
    final percent = (ratio * 100).round();
    final isExceeded = ratio >= 1.0;
    final isWarning = ratio >= 0.8 && !isExceeded;

    final statusColor = isExceeded
        ? palette.expense
        : isWarning
            ? palette.warning
            : palette.accent;
    final badgeText = isExceeded
        ? 'Aşıldı (%$percent)'
        : isWarning
            ? 'Uyarı (%$percent)'
            : '%$percent';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isExceeded || isWarning)
              ? statusColor.withValues(alpha: 0.45)
              : palette.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: clamped,
              minHeight: 8,
              backgroundColor: palette.raised,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${Formatters.currency(spent, masked: isPrivacyMode)} / ${Formatters.currency(budget.monthlyLimit, masked: isPrivacyMode)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                isPrivacyMode
                    ? '%$percent'
                    : isExceeded
                        ? '${Formatters.currency(spent - budget.monthlyLimit)} aşım'
                        : '${Formatters.currency(budget.monthlyLimit - spent)} kaldı',
                style: TextStyle(
                  fontSize: 12,
                  color: isExceeded ? palette.expense : palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Düzenle'),
              ),
              TextButton.icon(
                onPressed: onDelete,
                style: TextButton.styleFrom(foregroundColor: palette.expense),
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('Kaldır'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
