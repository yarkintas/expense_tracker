import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class SummaryCard extends StatelessWidget {
  final double balance;
  final double income;
  final double expense;
  final String label;
  final double? expenseChangePercent;
  final bool isPrivacyMode;

  const SummaryCard({
    super.key,
    required this.balance,
    required this.income,
    required this.expense,
    this.label = 'Toplam Bakiye',
    this.expenseChangePercent,
    this.isPrivacyMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final change = expenseChangePercent;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: palette.heroBackground,
        borderRadius: BorderRadius.circular(24),
        border: isDark ? Border.all(color: palette.border) : null,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: palette.heroMuted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (change != null && !isPrivacyMode)
                _ComparisonPill(
                  changePercent: change,
                  incomeColor: palette.heroIncome,
                  expenseColor: palette.heroExpense,
                  neutralColor: palette.heroMuted,
                ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                Formatters.currency(balance, masked: isPrivacyMode),
                style: TextStyle(
                  color: palette.heroText,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _StatItem(
                  icon: Icons.arrow_downward,
                  title: 'Gelir',
                  amount: income,
                  masked: isPrivacyMode,
                  iconColor: palette.heroIncome,
                  labelColor: palette.heroMuted,
                  valueColor: palette.heroText,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _StatItem(
                  icon: Icons.arrow_upward,
                  title: 'Gider',
                  amount: expense,
                  masked: isPrivacyMode,
                  iconColor: palette.heroExpense,
                  labelColor: palette.heroMuted,
                  valueColor: palette.heroText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComparisonPill extends StatelessWidget {
  final double changePercent;
  final Color incomeColor;
  final Color expenseColor;
  final Color neutralColor;

  const _ComparisonPill({
    required this.changePercent,
    required this.incomeColor,
    required this.expenseColor,
    required this.neutralColor,
  });

  @override
  Widget build(BuildContext context) {
    final rounded = changePercent.round();
    final isLower = rounded < 0;
    final isSame = rounded == 0;
    final color = isSame
        ? neutralColor
        : (isLower ? incomeColor : expenseColor);
    final text = isSame
        ? 'Geçen ayla aynı'
        : isLower
            ? 'Geçen aya göre %${rounded.abs()} az'
            : 'Geçen aya göre %$rounded fazla';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final double amount;
  final bool masked;
  final Color iconColor;
  final Color labelColor;
  final Color valueColor;

  const _StatItem({
    required this.icon,
    required this.title,
    required this.amount,
    required this.masked,
    required this.iconColor,
    required this.labelColor,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  Formatters.currency(amount, masked: masked),
                  style: TextStyle(
                    color: valueColor,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
