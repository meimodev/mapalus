import 'package:flutter/services.dart';

/// Live formatter for the national part of an Indonesian phone number.
///
/// Keeps digits only and groups them `3-4-4-…` (e.g. `812 3456 7890`) while
/// preserving the caret position. The leading `0`/`62`/`+62` is not stripped
/// here — that happens on submit via `phoneCleanUseCountryCode`.
class IndonesianPhoneInputFormatter extends TextInputFormatter {
  const IndonesianPhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    // Count digits up to the caret so the caret can be re-placed after grouping.
    final selEnd = newValue.selection.end.clamp(0, newValue.text.length);
    final digitsBeforeCaret = newValue.text
        .substring(0, selEnd)
        .replaceAll(RegExp(r'\D'), '')
        .length;

    final formatted = _group(digits);

    // Walk the formatted string, advancing past [digitsBeforeCaret] digits.
    var caret = formatted.length;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (seen >= digitsBeforeCaret) {
        caret = i;
        break;
      }
      if (RegExp(r'\d').hasMatch(formatted[i])) seen++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: caret),
    );
  }

  /// `3-4-4-…`: first block 3 digits, then blocks of 4, space-separated.
  String _group(String digits) {
    if (digits.isEmpty) return '';
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      // Space before a new block: after the 3rd digit, then every 4 thereafter.
      if (i == 3 || (i > 3 && (i - 3) % 4 == 0)) buf.write(' ');
      buf.write(digits[i]);
    }
    return buf.toString();
  }
}
