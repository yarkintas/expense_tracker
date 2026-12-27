import 'package:intl/intl.dart';

abstract final class Formatters {
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  static final DateFormat _dateFormatter = DateFormat('dd MMM yyyy', 'tr_TR');
  static final DateFormat _monthYearFormatter = DateFormat('MMMM yyyy', 'tr_TR');
  static final DateFormat _weekdayShortFormatter = DateFormat('E', 'tr_TR');
  static final DateFormat _monthShortFormatter = DateFormat('MMM', 'tr_TR');
  static final DateFormat _dayMonthShortFormatter = DateFormat('d MMM', 'tr_TR');

  static String currency(double amount) => _currencyFormatter.format(amount);

  static String date(DateTime date) => _dateFormatter.format(date);

  static String monthYear(DateTime date) {
    final raw = _monthYearFormatter.format(date);
    if (raw.isEmpty) return raw;
    return '${raw[0].toUpperCase()}${raw.substring(1)}';
  }

  static String weekdayShort(DateTime date) =>
      _weekdayShortFormatter.format(date);

  static String monthShort(DateTime date) => _monthShortFormatter.format(date);

  static String dayMonthShort(DateTime date) =>
      _dayMonthShortFormatter.format(date);

  static String yearMonthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  static String dayGroupHeader(DateTime date, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Bugün';
    if (diff == 1) return 'Dün';
    return Formatters.date(date);
  }

  static String normalizeTurkish(String input) {
    final buffer = StringBuffer();
    for (final rune in input.trim().runes) {
      final char = String.fromCharCode(rune);
      switch (char) {
        case 'İ':
          buffer.write('i');
        case 'I':
          buffer.write('ı');
        case 'Ğ':
          buffer.write('ğ');
        case 'Ü':
          buffer.write('ü');
        case 'Ş':
          buffer.write('ş');
        case 'Ö':
          buffer.write('ö');
        case 'Ç':
          buffer.write('ç');
        default:
          buffer.write(char.toLowerCase());
      }
    }
    return buffer.toString();
  }

  static double? parseAmount(String raw) {
    var cleaned = raw.replaceAll('₺', '').replaceAll(' ', '').trim();
    if (cleaned.isEmpty) return null;

    final lastComma = cleaned.lastIndexOf(',');
    final lastDot = cleaned.lastIndexOf('.');

    if (lastComma != -1 && lastDot != -1) {
      if (lastComma > lastDot) {
        // 1.250,50 -> 1250.50
        cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
      } else {
        // 1,250.50 -> 1250.50
        cleaned = cleaned.replaceAll(',', '');
      }
    } else if (lastComma != -1) {
      final commaCount = ','.allMatches(cleaned).length;
      if (commaCount > 1) return null;
      cleaned = cleaned.replaceAll(',', '.');
    } else if (lastDot != -1) {
      final dotCount = '.'.allMatches(cleaned).length;
      if (dotCount > 1) {
        // Treat multiple dots as thousands separators only if grouped by 3
        final parts = cleaned.split('.');
        final validThousands = parts.first.isNotEmpty &&
            parts.skip(1).every((p) => p.length == 3);
        if (!validThousands) return null;
        cleaned = cleaned.replaceAll('.', '');
      }
    }

    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed <= 0) {
      return null;
    }
    return parsed;
  }

  static String formatEditableAmount(double amount) {
    if (amount == amount.truncateToDouble()) {
      return amount.toInt().toString();
    }
    return amount.toStringAsFixed(2).replaceAll('.', ',');
  }

  static String compact(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}k';
    }
    return value.toStringAsFixed(0);
  }
}
