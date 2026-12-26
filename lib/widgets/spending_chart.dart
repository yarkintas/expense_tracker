import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../utils/formatters.dart';

class SpendingChart extends StatelessWidget {
  final List<TransactionModel> transactions;
  final List<CategoryModel> categories;

  const SpendingChart({
    super.key,
    required this.transactions,
    required this.categories,
  });

  CategoryModel _resolveCategory(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return fallbackCategory;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final expenses =
        transactions.where((t) => t.type == TransactionType.expense).toList();

    if (expenses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text(
            'Henüz gider kaydı bulunmuyor.',
            style: TextStyle(color: colorScheme.onSurfaceVariant),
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

    final sections = sortedEntries.map((entry) {
      final category = _resolveCategory(entry.key);
      return PieChartSectionData(
        color: category.color,
        value: entry.value,
        title: '',
        radius: 26,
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
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Formatters.currency(totalExpense),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final entry in sortedEntries)
          _CategoryLegendRow(
            category: _resolveCategory(entry.key),
            amount: entry.value,
            percent: totalExpense > 0 ? (entry.value / totalExpense) * 100 : 0,
          ),
      ],
    );
  }
}

class _CategoryLegendRow extends StatelessWidget {
  final CategoryModel category;
  final double amount;
  final double percent;

  const _CategoryLegendRow({
    required this.category,
    required this.amount,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
              style: const TextStyle(fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '%${percent.round()}',
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            Formatters.currency(amount),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
