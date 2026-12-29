import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../transfer/order_flow.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';
import '../widgets/txn.dart';

String percent(int bp) =>
    '${bp ~/ 100}${bp % 100 == 0 ? '' : ',${(bp % 100).toString().padLeft(2, '0').replaceAll(RegExp(r'0+$'), '')}'}%';

class DepositsPage extends StatelessWidget {
  const DepositsPage({super.key});

  Future<void> _close(BuildContext context, AppStore store, Deposit d) async {
    final card = store.cards.where((c) => c.currency == Currency.uzs).firstOrNull;
    if (card == null) return;
    final early = depositProducts.firstWhere((p) => p.id == d.productId).early;
    final yes = await confirm(
      context,
      title: 'Omonat yopilsinmi?'.tr,
      body: early
          ? 'Asosiy summa va yigʻilgan foiz {c} kartasiga qaytadi.'.trp({'c': card.masked})
          : 'Muddatidan oldin yopilsa foiz kuyadi. Faqat asosiy summa {c} kartasiga qaytadi.'.trp({
              'c': card.masked,
            }),
      action: 'Omonatni yopish'.tr,
    );
    if (!yes || !context.mounted) return;
    await store.run((a) => a.closeDeposit(d.id, card.id));
    if (context.mounted) toast(context, 'Omonat qaytarildi'.tr);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    return Screen(
      title: 'Omonatlar'.tr,
      children: [
        if (store.data.deposits.isNotEmpty) ...[
          Heading('Mening omonatlarim'.tr, top: 8),
          Group(
            children: [
              for (final d in store.data.deposits)
                Line(
                  icon: Icons.account_balance_wallet_outlined,
                  title: money(d.amount, Currency.uzs),
                  subtitle: '{t}, {r} yillik, {d} dan'.trp({
                    't': d.title.tr,
                    'r': percent(d.rate),
                    'd': dayLabel(d.openedAt),
                  }),
                  trailing: Icon(Icons.close_rounded, color: context.c.ink2, size: 20),
                  onTap: () => _close(context, store, d),
                ),
            ],
          ),
        ],
        Heading('Yangi omonat'.tr, top: store.data.deposits.isEmpty ? 8 : 28),
        for (final p in depositProducts)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: context.c.surface,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => push(context, OpenDepositPage(product: p)),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.title.tr, style: context.t.titleMedium),
                            const SizedBox(height: 5),
                            Text(
                              '{m} oy, kamida {s}'.trp({
                                'm': p.months,
                                's': money(p.min, Currency.uzs),
                              }),
                              style: context.t.bodySmall,
                            ),
                            Text(
                              p.early
                                  ? 'Istagan paytda foizi bilan yechiladi'.tr
                                  : 'Muddat oxirigacha saqlanadi'.tr,
                              style: context.t.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(percent(p.rate), style: wide(24, color: context.c.goldInk)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        Note('Omonatni litsenziyali hamkor bank qabul qiladi. Hozirgi stavkalar sinov uchun.'.tr),
      ],
    );
  }
}

class OpenDepositPage extends StatefulWidget {
  const OpenDepositPage({super.key, required this.product});
  final DepositProduct product;
  @override
  State<OpenDepositPage> createState() => _OpenDepositPageState();
}

class _OpenDepositPageState extends State<OpenDepositPage> {
  late final _amount = TextEditingController(
    text: money(widget.product.min, Currency.uzs, unit: false),
  );
  String? _fromId;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final store = context.watch<AppStore>();
    final cards = store.cards.where((c) => c.currency == Currency.uzs && !c.frozen).toList();
    final from = cards.where((c) => c.id == _fromId).firstOrNull ?? cards.firstOrNull;
    final amount = parseMoney(_amount.text);
    final interest = amount * p.rate * p.months ~/ (10000 * 12);
    return Screen(
      title: p.title.tr,
      bottom: PrimaryButton(
        'Davom etish'.tr,
        onTap: from == null || amount < p.min || amount > from.balance
            ? null
            : () => push(
                context,
                ConfirmPage(
                  order: Order(
                    kind: OrderKind.depositOpen,
                    fromCardId: from.id,
                    amount: amount,
                    title: 'Omonat ochish',
                    subtitle: p.title,
                    targetId: p.id,
                    category: Category.savings,
                  ),
                ),
              ),
      ),
      children: [
        CardPicker(
          label: 'Qayerdan'.tr,
          cards: cards,
          value: from,
          onChanged: (c) => setState(() => _fromId = c.id),
        ),
        AmountField(
          controller: _amount,
          card: from,
          onChanged: () => setState(() {}),
          error: amount > 0 && amount < p.min
              ? 'Eng kam summa {min}'.trp({'min': money(p.min, Currency.uzs)})
              : null,
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: context.c.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Pair('Yillik foiz'.tr, percent(p.rate)),
              Pair('Muddat'.tr, '{m} oy'.trp({'m': p.months})),
              Pair('Foiz daromadi'.tr, money(interest, Currency.uzs)),
              Pair('Oxirida olasiz'.tr, money(amount + interest, Currency.uzs), strong: true),
            ],
          ),
        ),
      ],
    );
  }
}
