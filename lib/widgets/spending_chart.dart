import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/transaction_model.dart';
import '../models/category_model.dart';

class SpendingChart extends StatelessWidget {
  final List<TransactionModel> transactions;
  final List<CategoryModel> categories;

  const SpendingChart({
    super.key,
    required this.transactions,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    // Sadece giderleri topla
    final expenses = transactions.where((t) => t.type == TransactionType.expense).toList();
    if (expenses.isEmpty) {
      return const SizedBox.shrink(); // Veri yoksa gösterme
    }

    // Kategoriye göre harcamaları grupla
    final Map<String, double> categorySums = {};
    for (var exp in expenses) {
      categorySums[exp.categoryId] = (categorySums[exp.categoryId] ?? 0) + exp.amount;
    }

    final sections = categorySums.entries.map((entry) {
      final category = categories.firstWhere((c) => c.id == entry.key, orElse: () => categories.last);
      return PieChartSectionData(
        color: category.color,
        value: entry.value,
        title: '', // İsim gizlendi, radius küçültülecek
        radius: 20,
      );
    }).toList();

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).dividerColor.withOpacity(0.5)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Harcama Dağılımı (Giderler)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 150,
            child: PieChart(
              PieChartData(
                sectionsSpace: 4,
                centerSpaceRadius: 60,
                sections: sections,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
