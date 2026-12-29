/// Brendga oid hamma narsa shu yerda. Nom o'zgarsa, faqat shu faylni (va
/// android/app/src/main/res/values/strings.xml dagi app_name ni) almashtiring.
abstract final class Brand {
  static const name = 'Joha Bank';
  static const word = 'JOHA';
  static const wordTail = 'BANK';
  static const cardName = 'Joha Card';

  /// QR kodlar sxemasi: joha://pay?to=...&amount=...
  static const qrScheme = 'joha';

  /// Haqiqiy server ulanmaguncha `true`. Ekranlarda "Sinov" belgisi chiqadi.
  static const demo = true;
}
