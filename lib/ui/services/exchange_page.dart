import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../data/rules.dart';
import '../../state/app_store.dart';
import '../cards/add_card_page.dart';
import '../transfer/order_flow.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';

class ExchangePage extends StatefulWidget {
  const ExchangePage({super.key});
  @override
  State<ExchangePage> createState() => _ExchangePageState();
}

class _ExchangePageState extends State<ExchangePage> {
  final _amount = TextEditingController();
  String? _fromId;
  String? _toId;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final active = store.cards.where((c) => !c.frozen).toList();
    if (active.map((c) => c.currency).toSet().length < 2) {
      return Screen(
        title: 'Ayirboshlash'.tr,
        children: [
          Empty(
            icon: Icons.currency_exchange_rounded,
            title: 'Valyuta kartasi yoʻq'.tr,
            body: 'Ayirboshlash uchun soʻm va dollar kartasi kerak.'.tr,
            action: PrimaryButton(
              'Dollar kartasini ochish'.tr,
              onTap: () => push(context, const IssueCardPage()),
            ),
          ),
        ],
      );
    }
    final from = store.cardById(_fromId ?? '') ?? store.primaryCard ?? active.first;
    final targets = active.where((c) => c.currency != from.currency).toList();
    BankCard? to = store.cardById(_toId ?? '');
    if (to == null || to.currency == from.currency) to = targets.firstOrNull;
    final amount = parseMoney(_amount.text);
    final get = to == null ? 0 : convert(store.data.rates, amount, from.currency, to.currency);
    final cur = from.currency == Currency.uzs ? to?.currency : from.currency;
    final rate = store.data.rates.where((r) => r.currency == cur).firstOrNull;

    return Screen(
      title: 'Ayirboshlash'.tr,
      bottom: PrimaryButton(
        'Davom etish'.tr,
        onTap: to != null && get > 0 && amount <= from.balance
            ? () => push(
                context,
                ConfirmPage(
                  order: Order(
                    kind: OrderKind.exchange,
                    fromCardId: from.id,
                    amount: amount,
                    title: 'Valyuta ayirboshlash',
                    subtitle: '${from.currency.code} / ${to!.currency.code}',
                    targetId: to.id,
                    category: Category.exchange,
                  ),
                ),
              )
            : null,
      ),
      children: [
        CardPicker(
          label: 'Beraman'.tr,
          cards: active,
          value: from,
          onChanged: (c) => setState(() {
            _fromId = c.id;
            _amount.clear();
          }),
        ),
        AmountField(controller: _amount, card: from, onChanged: () => setState(() {})),
        Center(
          child: IconButton(
            tooltip: 'Yoʻnalishni almashtirish'.tr,
            onPressed: to == null
                ? null
                : () => setState(() {
                    _fromId = to!.id;
                    _toId = from.id;
                    _amount.clear();
                  }),
            icon: const LeafIcon(Icons.swap_vert_rounded, size: 48),
          ),
        ),
        const SizedBox(height: 8),
        CardPicker(
          label: 'Olaman'.tr,
          cards: targets,
          value: to,
          onChanged: (c) => setState(() => _toId = c.id),
        ),
        if (to != null) ...[
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(money(get, to.currency), style: context.t.displaySmall),
          ),
          if (rate != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '1 ${rate.currency.code} = ${money(from.currency == Currency.uzs ? rate.sell : rate.buy, Currency.uzs)}',
                style: context.t.bodySmall,
              ),
            ),
        ],
      ],
    );
  }
}
