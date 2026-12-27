import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class SpendingChart extends StatelessWidget {
  final List<TransactionModel> transactions;
  final List<CategoryModel> categories;
  final String? selectedCategoryId;
  final ValueChanged<String>? onCategoryTap;
  final bool isPrivacyMode;

  const SpendingChart({
    super.key,
    required this.transactions,
    required this.categories,
    this.selectedCategoryId,
    this.onCategoryTap,
    this.isPrivacyMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final expenses =
        transactions.where((t) => t.type == TransactionType.expense).toList();

    if (expenses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text(
            'Henüz gider kaydı bulunmuyor.',
            style: TextStyle(color: palette.textMuted),
          ),
        ),
      );
    }

    final categorySums = <String, double>{};
    var totalExpense = 0.0;
    for (final expense in expenses) {
      categorySums[expense.categoryId] =
          (categorySums[expense.categoryId] ?? 0.0) + expense.amount;
      totalExpense += expense.amount;
    }

    final sortedEntries = categorySums.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final hasSelection = selectedCategoryId != null;
    final sections = sortedEntries.map((entry) {
      final category = categoryById(
        entry.key,
        categories: categories,
        type: TransactionType.expense,
      );
      final isSelected = selectedCategoryId == category.id;
      return PieChartSectionData(
        color: hasSelection && !isSelected
            ? category.color.withValues(alpha: 0.35)
            : category.color,
        value: entry.value,
        title: '',
        radius: isSelected ? 32 : 26,
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 54,
                  sections: sections,
                  pieTouchData: onCategoryTap == null
                      ? null
                      : PieTouchData(
                          touchCallback: (event, response) {
                            if (event is! FlTapUpEvent) return;
                            final index =
                                response?.touchedSection?.touchedSectionIndex;
                            if (index == null ||
                                index < 0 ||
                                index >= sortedEntries.length) {
                              return;
                            }
                            onCategoryTap?.call(sortedEntries[index].key);
                          },
                        ),
                ),
              ),
              SizedBox(
                width: 96,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Toplam Gider',
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Formatters.currency(
                          totalExpense,
                          masked: isPrivacyMode,
                        ),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: palette.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (onCategoryTap != null) ...[
          const SizedBox(height: 4),
          Text(
            'Filtrelemek için kategoriye dokunun',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: palette.textMuted),
          ),
        ],
        const SizedBox(height: 12),
        for (final entry in sortedEntries)
          _CategoryLegendRow(
            category: categoryById(
              entry.key,
              categories: categories,
              type: TransactionType.expense,
            ),
            amount: entry.value,
            percent: totalExpense > 0 ? (entry.value / totalExpense) * 100 : 0,
            isSelected: selectedCategoryId == entry.key,
            isPrivacyMode: isPrivacyMode,
            onTap: onCategoryTap == null
                ? null
                : () => onCategoryTap?.call(entry.key),
          ),
      ],
    );
  }
}

class _CategoryLegendRow extends StatelessWidget {
  final CategoryModel category;
  final double amount;
  final double percent;
  final bool isSelected;
  final bool isPrivacyMode;
  final VoidCallback? onTap;

  const _CategoryLegendRow({
    required this.category,
    required this.amount,
    required this.percent,
    required this.isSelected,
    required this.isPrivacyMode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: isSelected
          ? palette.accent.withValues(alpha: 0.12)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: category.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 10),
              Icon(category.icon, size: 18, color: category.color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category.name,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? palette.accent : palette.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '%${percent.round()}',
                style: TextStyle(
                  fontSize: 12,
                  color: palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                Formatters.currency(amount, masked: isPrivacyMode),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
