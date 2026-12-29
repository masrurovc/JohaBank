import 'brand.dart';
import 'validators.dart';

class PayRequest {
  const PayRequest({required this.phone, this.amount});
  final String phone;
  final int? amount;

  String encode() => Uri(
    scheme: Brand.qrScheme,
    host: 'pay',
    queryParameters: {'to': phone, if (amount != null && amount! > 0) 'amount': '$amount'},
  ).toString();

  /// Begona yoki buzilgan kod uchun null.
  static PayRequest? decode(String raw) {
    final u = Uri.tryParse(raw.trim());
    if (u == null || u.scheme != Brand.qrScheme || u.host != 'pay') return null;
    final to = u.queryParameters['to'] ?? '';
    if (!RegExp(r'^\d{9}$').hasMatch(to) || !phoneValid(to)) return null;
    final a = int.tryParse(u.queryParameters['amount'] ?? '');
    return PayRequest(phone: to, amount: a != null && a > 0 && a < 100000000000 ? a : null);
  }
}
