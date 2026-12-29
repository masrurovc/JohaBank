import 'package:intl/intl.dart';

import '../../core/money.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../history/receipt.dart';
import 'kit.dart';

IconData categoryIcon(Category c) => switch (c) {
  Category.transfer => Icons.swap_horiz_rounded,
  Category.mobile => Icons.smartphone_rounded,
  Category.utility => Icons.bolt_rounded,
  Category.internet => Icons.wifi_rounded,
  Category.transport => Icons.directions_bus_rounded,
  Category.food => Icons.shopping_basket_outlined,
  Category.shopping => Icons.shopping_bag_outlined,
  Category.health => Icons.medical_services_outlined,
  Category.education => Icons.school_outlined,
  Category.government => Icons.account_balance_outlined,
  Category.entertainment => Icons.sports_esports_outlined,
  Category.savings => Icons.savings_outlined,
  Category.loan => Icons.request_quote_outlined,
  Category.income => Icons.south_west_rounded,
  Category.exchange => Icons.currency_exchange_rounded,
};

IconData groupIcon(ServiceGroup g) => switch (g) {
  ServiceGroup.mobile => Icons.smartphone_rounded,
  ServiceGroup.utility => Icons.bolt_rounded,
  ServiceGroup.internet => Icons.wifi_rounded,
  ServiceGroup.transport => Icons.directions_bus_rounded,
  ServiceGroup.government => Icons.account_balance_outlined,
  ServiceGroup.education => Icons.school_outlined,
  ServiceGroup.games => Icons.sports_esports_outlined,
  ServiceGroup.loans => Icons.request_quote_outlined,
  ServiceGroup.charity => Icons.volunteer_activism_outlined,
};

const _uzMonths = [
  'yanvar',
  'fevral',
  'mart',
  'aprel',
  'may',
  'iyun',
  'iyul',
  'avgust',
  'sentabr',
  'oktabr',
  'noyabr',
  'dekabr',
];
const _ruMonths = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];
const _ruMonthNames = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];

String monthName(DateTime d) {
  if (langNotifier.value == AppLang.ru) return _ruMonthNames[d.month - 1];
  final m = _uzMonths[d.month - 1];
  return m[0].toUpperCase() + m.substring(1);
}

String dayLabel(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = DateTime(
    n.year,
    n.month,
    n.day,
  ).difference(DateTime(d.year, d.month, d.day)).inHours;
  if (diff.abs() < 12) return 'Bugun'.tr;
  if (diff > 12 && diff < 36) return 'Kecha'.tr;
  final s = langNotifier.value == AppLang.ru
      ? '${d.day} ${_ruMonths[d.month - 1]}'
      : '${d.day}-${_uzMonths[d.month - 1]}';
  return d.year == n.year ? s : '$s ${d.year}';
}

String timeLabel(DateTime d) => DateFormat('HH:mm').format(d);

class TxnLine extends StatelessWidget {
  const TxnLine(this.t, {super.key, this.hide = false, this.showDay = false});
  final Txn t;
  final bool hide;
  final bool showDay;

  @override
  Widget build(BuildContext context) => Line(
    icon: categoryIcon(t.category),
    title: t.title.tr,
    subtitle: [
      if (showDay) dayLabel(t.at) else timeLabel(t.at),
      if (t.subtitle.isNotEmpty) t.subtitle.tr,
    ].join(', '),
    trailing: Text(
      hide ? '••••' : money(t.amount, t.currency, sign: true),
      style: context.t.titleMedium?.copyWith(
        color: t.income ? context.c.good : context.c.ink,
        fontSize: 15,
      ),
    ),
    onTap: () => push(context, ReceiptPage(txn: t)),
  );
}

class Pair extends StatelessWidget {
  const Pair(this.label, this.value, {super.key, this.strong = false});
  final String label;
  final String value;
  final bool strong;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(label, style: context.t.bodyMedium?.copyWith(color: context.c.ink2)),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: strong
                ? context.t.titleMedium
                : context.t.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}
