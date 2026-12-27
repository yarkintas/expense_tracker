import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class PeriodSelector extends StatelessWidget {
  final DateTime? selectedMonth;
  final DateTime fallbackMonth;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onToggleAllTime;
  final bool showAllTimeToggle;

  const PeriodSelector({
    super.key,
    required this.selectedMonth,
    required this.fallbackMonth,
    required this.onPrevious,
    required this.onNext,
    this.onToggleAllTime,
    this.showAllTimeToggle = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final month = selectedMonth;
    final isAllTime = showAllTimeToggle && month == null;
    final effectiveMonth = month ?? fallbackMonth;
    final label =
        isAllTime ? 'Tüm Zamanlar' : Formatters.monthYear(effectiveMonth);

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
          if (showAllTimeToggle && onToggleAllTime != null) ...[
            const SizedBox(width: 4),
            FilterChip(
              label: Text(isAllTime ? 'Bu Ay' : 'Tümü'),
              selected: isAllTime,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              onSelected: (_) => onToggleAllTime!(),
            ),
          ],
        ],
      ),
    );
  }
}
