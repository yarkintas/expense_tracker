import 'package:intl/intl.dart';

abstract final class Formatters {
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  static final DateFormat _dateFormatter = DateFormat('dd MMM yyyy', 'tr_TR');
  static final DateFormat _dateTimeFormatter =
      DateFormat('dd MMM yyyy HH:mm', 'tr_TR');
  static final DateFormat _monthYearFormatter = DateFormat('MMMM yyyy', 'tr_TR');
  static final DateFormat _weekdayShortFormatter = DateFormat('E', 'tr_TR');
  static final DateFormat _monthShortFormatter = DateFormat('MMM', 'tr_TR');
  static final DateFormat _dayMonthShortFormatter = DateFormat('d MMM', 'tr_TR');

  static const String maskedCurrency = '•••• ₺';

  static String currency(double amount, {bool masked = false}) =>
      masked ? maskedCurrency : _currencyFormatter.format(amount);

  static String date(DateTime date) => _dateFormatter.format(date);

  static String dateTime(DateTime date) => _dateTimeFormatter.format(date);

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

  static String dayKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  static String dayGroupHeader(DateTime date, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Bugün';
    if (diff == 1) return 'Dün';
    if (diff == -1) return 'Yarın';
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

  static bool hasMathOperator(String raw) {
    final cleaned = raw
        .replaceAll('₺', '')
        .replaceAll(' ', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-');
    if (cleaned.isEmpty) return false;
    // Ignore a lone leading minus (e.g. "-10").
    final start = cleaned.startsWith('-') ? 1 : 0;
    for (var i = start; i < cleaned.length; i++) {
      final ch = cleaned[i];
      if (ch == '+' || ch == '-' || ch == '*' || ch == '/') {
        return true;
      }
    }
    return false;
  }

  static double? parseAmount(String raw) {
    final cleaned = raw
        .replaceAll('₺', '')
        .replaceAll(' ', '')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .trim();
    if (cleaned.isEmpty) return null;

    final isExpression = hasMathOperator(cleaned);
    final double? parsed;
    if (isExpression) {
      final parser = _AmountExpressionParser(cleaned);
      final value = parser.parse();
      parsed = value == null ? null : (value * 1000000).roundToDouble() / 1000000;
    } else {
      parsed = parseSingleNumber(cleaned);
    }

    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed <= 0) {
      return null;
    }
    return parsed;
  }

  static double? parseSingleNumber(String raw) {
    var cleaned = raw.trim();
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
      final parts = cleaned.split('.');
      if (parts.length > 2) {
        // Multiple dots are valid Turkish thousands separators only if grouped by 3.
        final validThousands =
            parts.first.isNotEmpty && parts.skip(1).every((p) => p.length == 3);
        if (!validThousands) return null;
        cleaned = cleaned.replaceAll('.', '');
      } else {
        // Single dot: treat as Turkish thousands separator when grouped as 1.250 / 15.000
        // (exactly 3 digits after dot and non-zero integer part).
        final intPart = parts[0];
        final fracPart = parts[1];
        if (fracPart.length == 3 && intPart.isNotEmpty && intPart != '0') {
          cleaned = '$intPart$fracPart';
        }
      }
    }

    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed.isNaN || parsed.isInfinite) {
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

class _AmountExpressionParser {
  final String _input;
  int _pos = 0;

  _AmountExpressionParser(this._input);

  double? parse() {
    final result = _parseExpression();
    if (result == null || _pos != _input.length) {
      return null;
    }
    return result;
  }

  double? _parseExpression() {
    final first = _parseTerm();
    if (first == null) return null;
    var left = first;

    while (_pos < _input.length) {
      final op = _input[_pos];
      if (op != '+' && op != '-') break;
      _pos++;
      final right = _parseTerm();
      if (right == null) return null;
      left = op == '+' ? left + right : left - right;
    }
    return left;
  }

  double? _parseTerm() {
    final first = _parseFactor();
    if (first == null) return null;
    var left = first;

    while (_pos < _input.length) {
      final op = _input[_pos];
      if (op != '*' && op != '/') break;
      _pos++;
      final right = _parseFactor();
      if (right == null) return null;
      if (op == '/') {
        if (right == 0) return null;
        left = left / right;
      } else {
        left = left * right;
      }
    }
    return left;
  }

  double? _parseFactor() {
    if (_pos >= _input.length) return null;

    var sign = 1.0;
    final ch = _input[_pos];
    if (ch == '+') {
      _pos++;
    } else if (ch == '-') {
      sign = -1.0;
      _pos++;
    }

    final start = _pos;
    while (_pos < _input.length) {
      final c = _input[_pos];
      final isDigit = c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
      if (isDigit || c == ',' || c == '.') {
        _pos++;
      } else {
        break;
      }
    }
    if (_pos == start) return null;
    final token = _input.substring(start, _pos);
    final value = Formatters.parseSingleNumber(token);
    if (value == null) return null;
    return sign * value;
  }
}
