import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/expense_provider.dart';
import '../models/transaction_model.dart';
import '../utils/translations.dart';
import 'dart:math' as math;

enum ChartFilter { daily, weekly, monthly }

class IncomeExpenseBarChart extends StatefulWidget {
  const IncomeExpenseBarChart({super.key});

  @override
  State<IncomeExpenseBarChart> createState() => _IncomeExpenseBarChartState();
}

class _IncomeExpenseBarChartState extends State<IncomeExpenseBarChart> {
  ChartFilter _currentFilter = ChartFilter.daily;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final transactions = provider.transactions;
    final globalCurrency = provider.globalCurrency;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSegmentedControl(provider.language),
          const SizedBox(height: 24),
          SizedBox(
            height: 250,
            child: _buildChart(provider, transactions, globalCurrency),
          ),
          const SizedBox(height: 12),
          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegend(Colors.greenAccent, Translations.t(provider.language, 'income')),
              const SizedBox(width: 24),
              _buildLegend(Colors.redAccent.shade100, Translations.t(provider.language, 'expense')),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLegend(Color color, String text) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildSegmentedControl(String lang) {
    return SegmentedButton<ChartFilter>(
      segments: [
        ButtonSegment(value: ChartFilter.daily, label: Text(Translations.t(lang, 'daily'))),
        ButtonSegment(value: ChartFilter.weekly, label: Text(Translations.t(lang, 'weekly'))),
        ButtonSegment(value: ChartFilter.monthly, label: Text(Translations.t(lang, 'monthly'))),
      ],
      selected: {_currentFilter},
      onSelectionChanged: (Set<ChartFilter> newSelection) {
        setState(() {
          _currentFilter = newSelection.first;
        });
      },
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: Colors.amber.shade800.withOpacity(0.2),
        selectedForegroundColor: Colors.amber.shade900,
      ),
    );
  }

  Widget _buildChart(ExpenseProvider provider, List<TransactionModel> transactions, String globalCurrency) {
    List<BarChartGroupData> barGroups = [];
    List<String> xLabels = [];
    double maxY = 0;

    if (_currentFilter == ChartFilter.daily) {
      final now = DateTime.now();
      for (int i = 6; i >= 0; i--) {
        final targetDate = now.subtract(Duration(days: i));
        double income = 0;
        double expense = 0;
        
        for (var tx in transactions) {
          if (tx.date.year == targetDate.year && tx.date.month == targetDate.month && tx.date.day == targetDate.day) {
            final converted = provider.convert(tx.amount, tx.currency, globalCurrency);
            if (tx.type == TransactionType.income) {
              income += converted;
            } else {
              expense += converted;
            }
          }
        }
        
        maxY = math.max(maxY, math.max(income, expense));
        xLabels.add(DateFormat('E', provider.language).format(targetDate)); // Mon, Tue vs.
        barGroups.add(_makeGroupData(6 - i, income, expense));
      }
    } else if (_currentFilter == ChartFilter.weekly) {
      final now = DateTime.now();
      for (int i = 3; i >= 0; i--) {
        final weekStart = now.subtract(Duration(days: now.weekday - 1 + (i * 7)));
        final weekEnd = weekStart.add(const Duration(days: 6));
        
        double income = 0;
        double expense = 0;
        
        for (var tx in transactions) {
          if (tx.date.isAfter(weekStart.subtract(const Duration(days: 1))) && tx.date.isBefore(weekEnd.add(const Duration(days: 1)))) {
            final converted = provider.convert(tx.amount, tx.currency, globalCurrency);
            if (tx.type == TransactionType.income) {
              income += converted;
            } else {
              expense += converted;
            }
          }
        }
        maxY = math.max(maxY, math.max(income, expense));
        xLabels.add('HFT.${4 - i}');
        barGroups.add(_makeGroupData(3 - i, income, expense));
      }
    } else if (_currentFilter == ChartFilter.monthly) {
        final now = DateTime.now();
        for (int i = 5; i >= 0; i--) {
          int targetMonth = now.month - i;
          int targetYear = now.year;
          if (targetMonth <= 0) {
            targetMonth += 12;
            targetYear -= 1;
          }
          
          double income = 0;
          double expense = 0;
          
          for (var tx in transactions) {
            if (tx.date.year == targetYear && tx.date.month == targetMonth) {
              final converted = provider.convert(tx.amount, tx.currency, globalCurrency);
              if (tx.type == TransactionType.income) {
                income += converted;
              } else {
                expense += converted;
              }
            }
          }
          maxY = math.max(maxY, math.max(income, expense));
          xLabels.add(DateFormat('MMM', provider.language).format(DateTime(targetYear, targetMonth, 1)));
          barGroups.add(_makeGroupData(5 - i, income, expense));
        }
    }

    if (maxY == 0) maxY = 100;
    maxY = maxY * 1.2;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                if (value == 0) return const Text('');
                return Text(
                  _compactNumber(value),
                  style: const TextStyle(color: Colors.grey, fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                const style = TextStyle(color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 10);
                Widget text;
                if (value.toInt() >= 0 && value.toInt() < xLabels.length) {
                  text = Text(xLabels[value.toInt()], style: style);
                } else {
                  text = const Text('', style: style);
                }
                return SideTitleWidget(meta: meta, space: 8, child: text);
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barGroups: barGroups,
      ),
    );
  }

  String _compactNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return value.toStringAsFixed(0);
  }

  BarChartGroupData _makeGroupData(int x, double y1, double y2) {
    return BarChartGroupData(
      x: x,
      barsSpace: 4,
      barRods: [
        BarChartRodData(
          toY: y1,
          color: Colors.greenAccent,
          width: 8,
          borderRadius: BorderRadius.circular(4),
        ),
        BarChartRodData(
          toY: y2,
          color: Colors.redAccent.shade100,
          width: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}
