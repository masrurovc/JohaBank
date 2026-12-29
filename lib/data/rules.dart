import 'dart:math';

import '../core/money.dart';
import 'models.dart';

/// Kreditning yillik stavkasi, bazis punktda.
const loanRate = 2800;

/// Annuitet: har oy bir xil toʻlov, butun soʻmga yuqoriga yaxlitlanadi.
/// `rate` yillik, bazis punktda.
int annuity(int amount, int months, int rate) {
  final r = rate / 10000 / 12;
  final k = pow(1 + r, months);
  final exact = r == 0 ? amount / months : amount * r * k / (k - 1);
  return (exact / 100).ceil() * 100;
}

/// Bank foydalanuvchidan `buy` narxda oladi, unga `sell` narxda sotadi.
int convert(List<Rate> rates, int amount, Currency from, Currency to) {
  if (from == to) return amount;
  Rate r(Currency c) => rates.firstWhere((x) => x.currency == c);
  final uzs = from == Currency.uzs ? amount : amount * r(from).buy ~/ 100;
  return to == Currency.uzs ? uzs : uzs * 100 ~/ r(to).sell;
}
