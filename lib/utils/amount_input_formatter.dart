import 'package:flutter/services.dart';

class TurkishAmountInputFormatter extends TextInputFormatter {
  final bool allowExpressions;

  const TurkishAmountInputFormatter({this.allowExpressions = true});

  static final RegExp _exprCharRegex = RegExp(r'^[0-9.,+\-*/×÷−\s]$');
  static final RegExp _numberCharRegex = RegExp(r'^[0-9.,\s]$');
  static final RegExp _operatorRegex = RegExp(r'[+\-*/×÷−]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text;
    if (raw.isEmpty) return newValue;

    final allowed = allowExpressions ? _exprCharRegex : _numberCharRegex;
    final filteredBuffer = StringBuffer();
    var cursorInFiltered = 0;
    final rawCursor = newValue.selection.extentOffset.clamp(0, raw.length);

    for (var i = 0; i < raw.length; i++) {
      var ch = raw[i];
      if (!allowed.hasMatch(ch) || ch == ' ') {
        continue;
      }
      if (allowExpressions) {
        if (ch == '*') ch = '×';
        if (ch == '/') ch = '÷';
        if (ch == '−') ch = '-';
      }
      filteredBuffer.write(ch);
      if (i < rawCursor) {
        cursorInFiltered++;
      }
    }

    final filtered = filteredBuffer.toString();
    if (filtered.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    if (allowExpressions && _operatorRegex.hasMatch(filtered)) {
      return TextEditingValue(
        text: filtered,
        selection: TextSelection.collapsed(
          offset: cursorInFiltered.clamp(0, filtered.length),
        ),
      );
    }

    return _formatSingleNumber(filtered, cursorInFiltered);
  }

  TextEditingValue _formatSingleNumber(String input, int cursorOffset) {
    final commaIndex = input.indexOf(',');
    if (commaIndex != -1) {
      // Comma is the decimal separator; dots are thousands separators.
      final intRaw = input.substring(0, commaIndex).replaceAll('.', '');
      final fracRaw = input
          .substring(commaIndex + 1)
          .replaceAll(',', '')
          .replaceAll('.', '');
      final groupedInt = _groupDigits(intRaw);
      final formatted = '$groupedInt,$fracRaw';

      final sigBeforeCursor = _countNonDots(input, cursorOffset);
      final newCursor = _cursorAfterNonDots(formatted, sigBeforeCursor);
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: newCursor),
      );
    }

    final dotCount = '.'.allMatches(input).length;
    if (dotCount == 0) {
      final formatted = _groupDigits(input);
      final sigBeforeCursor = cursorOffset;
      final newCursor = _cursorAfterNonDots(formatted, sigBeforeCursor);
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: newCursor),
      );
    }

    final parts = input.split('.');
    final treatAsThousands = dotCount > 1 ||
        (parts.length == 2 &&
            parts[1].length == 3 &&
            parts[0].isNotEmpty &&
            parts[0] != '0');

    if (treatAsThousands) {
      final digits = input.replaceAll('.', '');
      final formatted = _groupDigits(digits);
      final sigBeforeCursor = _countNonDots(input, cursorOffset);
      final newCursor = _cursorAfterNonDots(formatted, sigBeforeCursor);
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: newCursor),
      );
    }

    // Preserve a decimal dot (e.g. "250.", "250.5", "250.50", "0.125").
    return TextEditingValue(
      text: input,
      selection: TextSelection.collapsed(
        offset: cursorOffset.clamp(0, input.length),
      ),
    );
  }

  static String _groupDigits(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  static int _countNonDots(String text, int endOffset) {
    final limit = endOffset.clamp(0, text.length);
    var count = 0;
    for (var i = 0; i < limit; i++) {
      if (text[i] != '.') count++;
    }
    return count;
  }

  static int _cursorAfterNonDots(String text, int targetCount) {
    if (targetCount <= 0) return 0;
    var count = 0;
    for (var i = 0; i < text.length; i++) {
      if (text[i] != '.') {
        count++;
        if (count == targetCount) {
          return i + 1;
        }
      }
    }
    return text.length;
  }
}
