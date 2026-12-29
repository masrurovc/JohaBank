import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../history/receipt.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';
import '../widgets/pin.dart';
import '../widgets/txn.dart';

/// Har qanday pul harakatining oxirgi bosqichi: hisob-kitob, tekshirish, tasdiqlash, natija.
class ConfirmPage extends StatefulWidget {
  const ConfirmPage({super.key, required this.order});
  final Order order;
  @override
  State<ConfirmPage> createState() => _ConfirmPageState();
}

class _ConfirmPageState extends State<ConfirmPage> {
  /// Shu sahifa uchun bitta kalit: ikki marta bosilsa ham pul bir marta yechiladi.
  final _key = AppStore.newKey();
  bool _busy = false;
  String? _error;
  late final Future<Quote> _quote = context.read<AppStore>().api.quote(widget.order);

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final store = context.read<AppStore>();
    final nav = Navigator.of(context);
    try {
      if (!await authorize(context, 'Toʻlovni tasdiqlash'.tr)) return;
      final txn = await store.run((a) => a.submit(widget.order, key: _key));
      await nav.pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => ReceiptPage(txn: txn, fresh: true)),
        (r) => r.isFirst,
      );
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final from = context.read<AppStore>().cardById(o.fromCardId);
    if (from == null) return Screen(children: [Note('Karta topilmadi'.tr)]);
    return FutureBuilder<Quote>(
      future: _quote,
      builder: (context, snap) {
        final q = snap.data;
        return Screen(
          title: 'Tekshirib tasdiqlang'.tr,
          bottom: PrimaryButton(
            q == null ? 'Tasdiqlash'.tr : '{s} yuborish'.trp({'s': money(q.total, from.currency)}),
            busy: _busy || (!snap.hasData && !snap.hasError),
            onTap: q == null ? null : _pay,
          ),
          children: [
            const SizedBox(height: 12),
            Text(o.title.tr, style: context.t.titleLarge),
            if (o.subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(o.subtitle.tr, style: context.t.bodySmall),
            ],
            const SizedBox(height: 18),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(money(o.amount, from.currency), style: context.t.displaySmall),
            ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: context.c.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Qayerdan'.tr,
                          style: context.t.bodyMedium?.copyWith(color: context.c.ink2),
                        ),
                      ),
                      MiniCard(from, width: 38),
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          '${from.title} ${from.masked}',
                          style: context.t.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  if (o.account.isNotEmpty) Pair('Hisob'.tr, o.account),
                  if (q != null) ...[
                    if (q.receive != null)
                      Pair('Tushadi'.tr, money(q.receive!, q.receiveCurrency!)),
                    Pair('Komissiya'.tr, q.fee == 0 ? 'Bepul'.tr : money(q.fee, from.currency)),
                    Pair('Jami yechiladi'.tr, money(q.total, from.currency), strong: true),
                  ],
                  if (o.note.isNotEmpty) Pair('Izoh'.tr, o.note),
                ],
              ),
            ),
            if (_error != null || snap.hasError) ...[
              const SizedBox(height: 14),
              Note(_error ?? errorText(snap.error!), icon: Icons.error_outline_rounded),
            ],
          ],
        );
      },
    );
  }
}

/// Avvalgi amalni qaytarish. Karta oʻchirilgan boʻlsa asosiy kartadan yechiladi.
void repeatOrder(BuildContext context, Order o) {
  final store = context.read<AppStore>();
  final card = store.cardById(o.fromCardId) ?? store.primaryCard;
  if (card == null) {
    toast(context, 'Avval karta qoʻshing'.tr);
    return;
  }
  if ((o.kind == OrderKind.own || o.kind == OrderKind.exchange) &&
      store.cardById(o.targetId) == null) {
    toast(context, 'Oluvchi karta ilovadan oʻchirilgan'.tr);
    return;
  }
  push(context, RepeatPage(order: o.copyWith(fromCardId: card.id)));
}

class RepeatPage extends StatefulWidget {
  const RepeatPage({super.key, required this.order});
  final Order order;
  @override
  State<RepeatPage> createState() => _RepeatPageState();
}

class _RepeatPageState extends State<RepeatPage> {
  late BankCard _from = context.read<AppStore>().cardById(widget.order.fromCardId)!;
  late final _amount = TextEditingController(
    text: money(widget.order.amount, _from.currency, unit: false),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cards = context
        .read<AppStore>()
        .cards
        .where((c) => c.currency == _from.currency && c.id != widget.order.targetId)
        .toList();
    return Screen(
      title: widget.order.title.tr,
      bottom: PrimaryButton(
        'Davom etish'.tr,
        onTap: parseMoney(_amount.text) == 0
            ? null
            : () => push(
                context,
                ConfirmPage(
                  order: widget.order.copyWith(
                    fromCardId: _from.id,
                    amount: parseMoney(_amount.text),
                  ),
                ),
              ),
      ),
      children: [
        if (widget.order.account.isNotEmpty || widget.order.subtitle.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(
              widget.order.account.isNotEmpty ? widget.order.account : widget.order.subtitle.tr,
              style: context.t.bodyMedium?.copyWith(color: context.c.ink2),
            ),
          ),
        CardPicker(
          label: 'Qayerdan'.tr,
          cards: cards,
          value: _from,
          onChanged: (c) => setState(() => _from = c),
        ),
        AmountField(controller: _amount, card: _from, onChanged: () => setState(() {})),
      ],
    );
  }
}

class AmountField extends StatelessWidget {
  const AmountField({
    super.key,
    required this.controller,
    required this.card,
    required this.onChanged,
    this.label,
    this.error,
    this.presets = const [],
    this.helper,
  });
  final TextEditingController controller;
  final BankCard? card;
  final VoidCallback onChanged;
  final String? label;
  final String? error;
  final String? helper;

  /// Soʻmda.
  final List<int> presets;

  @override
  Widget build(BuildContext context) {
    final cur = card?.currency ?? Currency.uzs;
    final entered = parseMoney(controller.text);
    final low = card != null && entered > card!.balance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Field(
          label: label ?? 'Summa'.tr,
          controller: controller,
          hint: '0',
          big: true,
          keyboard: TextInputType.numberWithOptions(decimal: cur != Currency.uzs),
          formatters: [AmountFormatter(allowCents: cur != Currency.uzs)],
          onChanged: (_) => onChanged(),
          error: error ?? (low ? 'Kartada bunday mablagʻ yoʻq'.tr : null),
          helper: helper,
          suffix: Padding(
            padding: const EdgeInsets.only(right: 18, left: 8),
            child: Text(
              cur == Currency.uzs ? cur.symbol.tr : cur.symbol,
              style: context.t.titleMedium?.copyWith(color: context.c.ink2),
            ),
          ),
        ),
        if (presets.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: TagRow(
              children: [
                for (final p in presets)
                  ChoiceTag(
                    groupDigits('$p'),
                    selected: entered == p * 100,
                    onTap: () {
                      controller.text = groupDigits('$p');
                      onChanged();
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
