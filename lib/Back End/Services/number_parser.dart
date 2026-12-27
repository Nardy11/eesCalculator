/// Reads and prints the numbers people type in the app.
///
/// Accepts Western (123), Arabic-Indic (١٢٣) and Persian (۱۲۳) digits, `.` or
/// `٫` as the decimal mark, and `,` or `٬` as thousands separators. A single
/// comma that is not followed by exactly three digits is read as a decimal
/// mark, so "0,45" is 0.45 and "1,250" is 1250.
double? parseNumber(String input) {
  final buffer = StringBuffer();
  for (final rune in input.trim().runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buffer.write(rune - 0x0660);
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buffer.write(rune - 0x06F0);
    } else if (rune == 0x066B) {
      buffer.write('.');
    } else if (rune == 0x066C) {
      buffer.write(',');
    } else {
      buffer.writeCharCode(rune);
    }
  }
  var text = buffer.toString();
  if (RegExp(r'^\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(text) &&
      !text.startsWith('0')) {
    text = text.replaceAll(',', '');
  } else if (RegExp(r'^\d*,\d+$').hasMatch(text)) {
    text = text.replaceAll(',', '.');
  }
  if (!RegExp(r'^(\d+\.?\d*|\.\d+)$').hasMatch(text)) return null;
  final value = double.tryParse(text);
  return value != null && value.isFinite ? value : null;
}

/// Whole numbers only ("3" and "3.0" are fine, "3.5" is not).
int? parseWholeNumber(String input) {
  final value = parseNumber(input);
  if (value == null || value != value.roundToDouble()) return null;
  return value.toInt();
}

/// 12345.6 -> "12,345.60"
String formatNumber(double value, {int decimals = 2}) {
  final fixed = value.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'), (match) => '${match[1]},');
  return parts.length == 1 ? whole : '$whole.${parts[1]}';
}

/// Drops trailing zeros: 100.0 -> "100", 1.50 -> "1.5".
String formatCompact(double value, {int decimals = 3}) {
  final text = formatNumber(value, decimals: decimals);
  if (!text.contains('.')) return text;
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// For filling a field: 1250.5 -> "1250.5".
String formatPlain(double value) =>
    formatCompact(value, decimals: 6).replaceAll(',', '');

double roundMoney(double value) => (value * 100).roundToDouble() / 100;
