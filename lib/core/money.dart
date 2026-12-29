import 'package:flutter/services.dart';

import 'i18n.dart';

/// Pul har doim butun sonda, eng kichik birlikda (tiyin, sent) saqlanadi.
/// `double` ishlatilmaydi: yaxlitlash xatosi pul yoʻqotishga olib keladi.
enum Currency {
  uzs('soʻm', 'UZS'),
  usd(r'$', 'USD'),
  eur('€', 'EUR');

  const Currency(this.symbol, this.code);
  final String symbol;
  final String code;
}

const _nbsp = '\u00A0';

String groupDigits(String digits) {
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(_nbsp);
    b.write(digits[i]);
  }
  return b.toString();
}

String money(int minor, Currency c, {bool sign = false, bool unit = true}) {
  final abs = minor.abs();
  final whole = groupDigits('${abs ~/ 100}');
  final cents = abs % 100;
  final frac = cents == 0 && c == Currency.uzs ? '' : ',${cents.toString().padLeft(2, '0')}';
  final prefix = minor < 0 ? '−' : (sign && minor > 0 ? '+' : '');
  if (!unit) return '$prefix$whole$frac';
  return c == Currency.uzs
      ? '$prefix$whole$frac$_nbsp${c.symbol.tr}'
      : '$prefix$whole$frac$_nbsp${c.symbol}';
}

/// "1 250 000,50" -> 125000050. Notoʻgʻri matn uchun 0.
int parseMoney(String text) {
  final clean = text.replaceAll(RegExp(r'[^0-9,.]'), '').replaceAll('.', ',');
  if (clean.isEmpty) return 0;
  final parts = clean.split(',');
  final whole = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
  final frac = parts.length > 1 ? parts[1].padRight(2, '0').substring(0, 2) : '00';
  return whole * 100 + (int.tryParse(frac) ?? 0);
}

/// Foizni bazis punktlarda hisoblaydi (50 = 0,5%), yuqoriga yaxlitlaydi.
int feeOf(int minor, int basisPoints) => (minor * basisPoints + 9999) ~/ 10000;

class AmountFormatter extends TextInputFormatter {
  const AmountFormatter({this.maxDigits = 11, this.allowCents = false});
  final int maxDigits;
  final bool allowCents;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    final raw = next.text.replaceAll('.', ',');
    final parts = raw.split(',');
    var digits = parts[0].replaceAll(RegExp(r'\D'), '');
    digits = digits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (digits.length > maxDigits) return old;
    var text = groupDigits(digits);
    if (allowCents && parts.length > 1) {
      final f = parts[1].replaceAll(RegExp(r'\D'), '');
      text = '${text.isEmpty ? '0' : text},${f.length > 2 ? f.substring(0, 2) : f}';
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// Raqamlarni berilgan guruhlarga boʻladi: karta 4-4-4-4, telefon 2-3-2-2.
class GroupFormatter extends TextInputFormatter {
  const GroupFormatter(this.groups);
  final List<int> groups;

  static String apply(String digits, List<int> groups) {
    final b = StringBuffer();
    var i = 0;
    for (final g in groups) {
      if (i >= digits.length) break;
      if (i > 0) b.write(' ');
      final end = i + g > digits.length ? digits.length : i + g;
      b.write(digits.substring(i, end));
      i = end;
    }
    return b.toString();
  }

  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    var digits = next.text.replaceAll(RegExp(r'\D'), '');
    final max = groups.fold(0, (a, b) => a + b);
    if (digits.length > max) digits = digits.substring(0, max);
    final text = apply(digits, groups);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class ExpiryFormatter extends TextInputFormatter {
  const ExpiryFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    var d = next.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 4) d = d.substring(0, 4);
    final t = d.length > 2 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}
