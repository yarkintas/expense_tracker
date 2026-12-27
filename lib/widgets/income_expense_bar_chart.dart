import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/transaction_model.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

enum ChartFilter { daily, weekly, monthly }

class IncomeExpenseBarChart extends StatefulWidget {
  final List<TransactionModel> transactions;
  final DateTime? referenceDate;
  final bool isPrivacyMode;

  const IncomeExpenseBarChart({
    super.key,
    required this.transactions,
    this.referenceDate,
    this.isPrivacyMode = false,
  });

  @override
  State<IncomeExpenseBarChart> createState() => _IncomeExpenseBarChartState();
}

class _IncomeExpenseBarChartState extends State<IncomeExpenseBarChart> {
  ChartFilter _currentFilter = ChartFilter.daily;

  DateTime _normalizeDay(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final incomeColor = palette.chartIncome;
    final expenseColor = palette.chartExpense;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<ChartFilter>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: ChartFilter.daily, label: Text('Günlük')),
            ButtonSegment(value: ChartFilter.weekly, label: Text('Haftalık')),
            ButtonSegment(value: ChartFilter.monthly, label: Text('Aylık')),
          ],
          selected: {_currentFilter},
          onSelectionChanged: (selection) {
            setState(() => _currentFilter = selection.first);
          },
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 220,
          child: _buildChart(
            palette: palette,
            incomeColor: incomeColor,
            expenseColor: expenseColor,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LegendDot(color: incomeColor, label: 'Gelir'),
            const SizedBox(width: 24),
            _LegendDot(color: expenseColor, label: 'Gider'),
          ],
        ),
      ],
    );
  }

  Widget _buildChart({
    required AppPalette palette,
    required Color incomeColor,
    required Color expenseColor,
  }) {
    final barGroups = <BarChartGroupData>[];
    final xLabels = <String>[];
    final tooltipLabels = <String>[];
    var maxY = 0.0;
    final now = widget.referenceDate ?? DateTime.now();
    final today = _normalizeDay(now);

    if (_currentFilter == ChartFilter.daily) {
      for (var i = 6; i >= 0; i--) {
        final targetDay = today.subtract(Duration(days: i));
        var income = 0.0;
        var expense = 0.0;

        for (final tx in widget.transactions) {
          if (_normalizeDay(tx.date) == targetDay) {
            if (tx.type == TransactionType.income) {
              income += tx.amount;
            } else if (tx.type == TransactionType.expense) {
              expense += tx.amount;
            }
          }
        }

        maxY = math.max(maxY, math.max(income, expense));
        xLabels.add(Formatters.weekdayShort(targetDay));
        tooltipLabels.add(Formatters.date(targetDay));
        barGroups.add(
          _makeGroupData(6 - i, income, expense, incomeColor, expenseColor),
        );
      }
    } else if (_currentFilter == ChartFilter.weekly) {
      final currentWeekStart = today.subtract(Duration(days: today.weekday - 1));
      for (var i = 3; i >= 0; i--) {
        final weekStart = currentWeekStart.subtract(Duration(days: i * 7));
        final weekEndExclusive = weekStart.add(const Duration(days: 7));
        var income = 0.0;
        var expense = 0.0;

        for (final tx in widget.transactions) {
          final txDay = _normalizeDay(tx.date);
          if (!txDay.isBefore(weekStart) && txDay.isBefore(weekEndExclusive)) {
            if (tx.type == TransactionType.income) {
              income += tx.amount;
            } else if (tx.type == TransactionType.expense) {
              expense += tx.amount;
            }
          }
        }

        maxY = math.max(maxY, math.max(income, expense));
        final label = Formatters.dayMonthShort(weekStart);
        xLabels.add(label);
        tooltipLabels.add('$label haftası');
        barGroups.add(
          _makeGroupData(3 - i, income, expense, incomeColor, expenseColor),
        );
      }
    } else {
      for (var i = 5; i >= 0; i--) {
        final targetDate = DateTime(now.year, now.month - i, 1);
        var income = 0.0;
        var expense = 0.0;

        for (final tx in widget.transactions) {
          if (tx.date.year == targetDate.year &&
              tx.date.month == targetDate.month) {
            if (tx.type == TransactionType.income) {
              income += tx.amount;
            } else if (tx.type == TransactionType.expense) {
              expense += tx.amount;
            }
          }
        }

        maxY = math.max(maxY, math.max(income, expense));
        xLabels.add(Formatters.monthShort(targetDate));
        tooltipLabels.add(Formatters.monthYear(targetDate));
        barGroups.add(
          _makeGroupData(5 - i, income, expense, incomeColor, expenseColor),
        );
      }
    }

    if (maxY == 0) maxY = 100;
    maxY *= 1.25;

    final labelStyle = TextStyle(
      color: palette.textMuted,
      fontSize: 10,
      fontWeight: FontWeight.w600,
    );

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => palette.heroBackground,
            tooltipPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 6,
            ),
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final periodTitle =
                  groupIndex >= 0 && groupIndex < tooltipLabels.length
                      ? tooltipLabels[groupIndex]
                      : '';
              final kind = rodIndex == 0 ? 'Gelir' : 'Gider';
              final color =
                  rodIndex == 0 ? palette.heroIncome : palette.heroExpense;
              return BarTooltipItem(
                '$periodTitle\n',
                TextStyle(
                  color: palette.heroMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text:
                        '$kind: ${Formatters.currency(rod.toY, masked: widget.isPrivacyMode)}',
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value >= meta.max - 0.001) {
                  return const SizedBox.shrink();
                }
                return Text(
                  widget.isPrivacyMode ? '•••' : Formatters.compact(value),
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 10,
                  ),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                final text = index >= 0 && index < xLabels.length
                    ? xLabels[index]
                    : '';
                return SideTitleWidget(
                  meta: meta,
                  space: 8,
                  child: Text(text, style: labelStyle),
                );
              },
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (value) => FlLine(
            color: palette.border,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: barGroups,
      ),
    );
  }

  BarChartGroupData _makeGroupData(
    int x,
    double income,
    double expense,
    Color incomeColor,
    Color expenseColor,
  ) {
    return BarChartGroupData(
      x: x,
      barsSpace: 4,
      barRods: [
        BarChartRodData(
          toY: income,
          color: incomeColor,
          width: 10,
          borderRadius: BorderRadius.circular(4),
        ),
        BarChartRodData(
          toY: expense,
          color: expenseColor,
          width: 10,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: context.palette.textMuted,
          ),
        ),
      ],
    );
  }
}
