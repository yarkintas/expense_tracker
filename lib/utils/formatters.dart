import 'package:intl/intl.dart';

abstract final class Formatters {
  static final NumberFormat _currencyFormatter = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  static final DateFormat _dateFormatter = DateFormat('dd MMM yyyy', 'tr_TR');
  static final DateFormat _weekdayShortFormatter = DateFormat('E', 'tr_TR');
  static final DateFormat _monthShortFormatter = DateFormat('MMM', 'tr_TR');
  static final DateFormat _dayMonthShortFormatter = DateFormat('d MMM', 'tr_TR');

  static String currency(double amount) => _currencyFormatter.format(amount);

  static String date(DateTime date) => _dateFormatter.format(date);

  static String weekdayShort(DateTime date) =>
      _weekdayShortFormatter.format(date);

  static String monthShort(DateTime date) => _monthShortFormatter.format(date);

  static String dayMonthShort(DateTime date) =>
      _dayMonthShortFormatter.format(date);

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
