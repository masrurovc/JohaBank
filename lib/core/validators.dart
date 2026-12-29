import '../data/models.dart';

String digitsOf(String s) => s.replaceAll(RegExp(r'\D'), '');

/// Karta raqamining nazorat raqami (Luhn).
bool luhnValid(String number) {
  final d = digitsOf(number);
  if (d.length < 16) return false;
  var sum = 0;
  for (var i = 0; i < d.length; i++) {
    var n = int.parse(d[d.length - 1 - i]);
    if (i.isOdd) {
      n *= 2;
      if (n > 9) n -= 9;
    }
    sum += n;
  }
  return sum % 10 == 0;
}

/// Boshlangʻich raqamlardan toʻlov tizimini aniqlaydi.
CardNetwork? networkOf(String number) {
  final d = digitsOf(number);
  if (d.startsWith('8600') || d.startsWith('5614')) return CardNetwork.uzcard;
  if (d.startsWith('9860')) return CardNetwork.humo;
  if (d.startsWith('4')) return CardNetwork.visa;
  if (RegExp(r'^(5[1-5]|2[2-7])').hasMatch(d)) return CardNetwork.mastercard;
  return null;
}

/// "08/29" muddati oʻtmaganmi. Karta oyning oxirgi kunigacha amal qiladi.
bool expiryValid(String text, DateTime now) {
  final d = digitsOf(text);
  if (d.length != 4) return false;
  final m = int.parse(d.substring(0, 2));
  final y = 2000 + int.parse(d.substring(2));
  if (m < 1 || m > 12) return false;
  final end = DateTime(y, m + 1);
  return end.isAfter(now) && y <= now.year + 15;
}

bool phoneValid(String text) => digitsOf(text).length == 9;

bool passportValid(String text) =>
    RegExp(r'^[A-Z]{2}\d{7}$').hasMatch(text.replaceAll(' ', '').toUpperCase());

/// JSHSHIR 14 raqam. Birinchi raqam jins va asrni, keyingi olti raqam
/// tugʻilgan kunni (KKOOYY) bildiradi; sana kiritilgan boʻlsa mosligini tekshiramiz.
bool pinflValid(String text, {DateTime? birth}) {
  final d = digitsOf(text);
  if (d.length != 14) return false;
  if (birth == null) return true;
  String p(int n) => n.toString().padLeft(2, '0');
  return d.substring(1, 7) == '${p(birth.day)}${p(birth.month)}${p(birth.year % 100)}';
}

/// Juda oson topiladigan kodlar: 0000, 1234, 4321.
bool pinWeak(String pin) {
  if (pin.split('').toSet().length == 1) return true;
  var up = true, down = true;
  for (var i = 1; i < pin.length; i++) {
    final diff = pin.codeUnitAt(i) - pin.codeUnitAt(i - 1);
    if (diff != 1) up = false;
    if (diff != -1) down = false;
  }
  return up || down;
}
