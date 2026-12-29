import 'dart:math' as math;

import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../widgets/kit.dart';
import '../widgets/txn.dart';

/// Olti oylik xarajat ustunlari (bosilsa oy tanlanadi) va tanlangan oy turlari.
/// Bitta oʻlchov boʻlgani uchun bitta rang ishlatiladi; tanlangan oy ajralib turadi.
class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});
  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  int _back = 0;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final now = DateTime.now();
    final months = [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i)];
    final totals = [for (final m in months) store.spendingIn(m).values.fold(0, (a, b) => a + b)];
    final sel = 5 - _back;
    final parts = store.spendingIn(months[sel]);
    final total = totals[sel];
    final income = store.data.txns
        .where((t) => t.category == Category.income)
        .where((t) => t.at.year == months[sel].year && t.at.month == months[sel].month)
        .fold(0, (a, t) => a + store.toUzs(t.amount, t.currency));
    final top = parts.isEmpty ? 1 : parts.values.first;

    return Screen(
      title: 'Xarajatlar tahlili'.tr,
      children: [
        const SizedBox(height: 8),
        Text(monthName(months[sel]), style: context.t.bodyMedium?.copyWith(color: context.c.ink2)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(money(total, Currency.uzs), style: context.t.displaySmall),
        ),
        const SizedBox(height: 6),
        Text('Tushum {s}'.trp({'s': money(income, Currency.uzs)}), style: context.t.bodySmall),
        const SizedBox(height: 26),
        SizedBox(
          height: 190,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 6; i++)
                Expanded(
                  child: _Bar(
                    label: monthName(months[i]).substring(0, 3),
                    name: monthName(months[i]),
                    value: totals[i],
                    max: totals.reduce(math.max),
                    selected: i == sel,
                    onTap: () => setState(() => _back = 5 - i),
                  ),
                ),
            ],
          ),
        ),
        Heading('Turlari boʻyicha'.tr),
        if (parts.isEmpty)
          Empty(
            icon: Icons.bar_chart_rounded,
            title: 'Bu oyda xarajat yoʻq'.tr,
            body: 'Boshqa oyni tanlang.'.tr,
          )
        else
          for (final e in parts.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                children: [
                  LeafIcon(categoryIcon(e.key)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(e.key.label.tr, style: context.t.bodyMedium)),
                            Text(
                              money(e.value, Currency.uzs),
                              style: context.t.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: [
                            Expanded(child: Meter(e.value / top)),
                            SizedBox(
                              width: 44,
                              child: Text(
                                e.value * 100 < total
                                    ? '<1%'
                                    : '${(e.value * 100 / total).round()}%',
                                textAlign: TextAlign.right,
                                style: context.t.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.name,
    required this.value,
    required this.max,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final String name;
  final int value;
  final int max;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final mln = value / 100000000;
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, ${money(value, Currency.uzs)}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '{n} mln'.trp({'n': mln.toStringAsFixed(1).replaceAll('.', ',')}),
              maxLines: 1,
              style: context.t.labelSmall?.copyWith(fontSize: 11, color: selected ? c.ink : c.ink2),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 28,
              height: max == 0 ? 3 : 3 + 130 * value / max,
              decoration: BoxDecoration(
                color: selected ? c.gold : c.line,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
              ),
            ),
            Container(height: 1, color: c.line),
            const SizedBox(height: 8),
            Text(
              label,
              style: context.t.labelSmall?.copyWith(
                color: selected ? c.ink : c.ink2,
                fontWeight: selected ? FontWeight.w600 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
