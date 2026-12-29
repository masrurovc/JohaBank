import 'dart:async';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../core/security.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../history/history_page.dart';
import '../transfer/order_flow.dart';
import '../transfer/transfer_page.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';
import '../widgets/pin.dart';
import '../widgets/txn.dart';
import 'add_card_page.dart';

class CardPage extends StatelessWidget {
  const CardPage({super.key, required this.id});
  final String id;

  Future<void> _save(BuildContext context, BankCard next, String done) async {
    try {
      await context.read<AppStore>().run((a) => a.updateCard(next));
      if (context.mounted) toast(context, done);
    } catch (e) {
      if (context.mounted) toast(context, errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final card = store.cardById(id);
    if (card == null) return const Scaffold();
    final txns = store.data.txns.where((t) => t.cardId == id).take(4).toList();

    return Screen(
      title: card.title,
      onRefresh: store.refresh,
      children: [
        CardFace(card, hideBalance: store.hideBalance),
        const SizedBox(height: 14),
        Row(
          children: [
            if (card.currency == Currency.uzs) ...[
              Expanded(
                child: QuietButton(
                  'Oʻtkazish'.tr,
                  icon: Icons.arrow_outward_rounded,
                  onTap: card.frozen
                      ? null
                      : () => push(context, TransferPage(fromCardId: card.id)),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: QuietButton(
                card.frozen ? 'Faollashtirish'.tr : 'Muzlatish'.tr,
                icon: card.frozen ? Icons.wb_sunny_outlined : Icons.ac_unit_rounded,
                onTap: () async {
                  if (card.frozen && !await authorize(context, 'Kartani faollashtirish'.tr)) return;
                  if (!context.mounted) return;
                  await _save(
                    context,
                    card.copyWith(frozen: !card.frozen),
                    card.frozen ? 'Karta faollashtirildi'.tr : 'Karta muzlatildi'.tr,
                  );
                },
              ),
            ),
          ],
        ),
        Heading('Sozlamalar'.tr),
        Group(
          children: [
            if (card.issued)
              Line(
                icon: Icons.pin_outlined,
                title: 'Rekvizitlarni koʻrsatish'.tr,
                subtitle: 'Toʻliq raqam, muddat va CVV'.tr,
                chevron: true,
                onTap: () async {
                  if (await authorize(context, 'Karta rekvizitlarini koʻrish'.tr) &&
                      context.mounted) {
                    unawaited(push(context, _SecretsPage(card: card)));
                  }
                },
              ),
            Line(
              icon: Icons.star_outline_rounded,
              title: 'Asosiy karta'.tr,
              subtitle: 'Toʻlovlar shu kartadan boshlanadi'.tr,
              trailing: Switch(
                value: card.primary,
                onChanged: card.primary
                    ? null
                    : (_) =>
                          _save(context, card.copyWith(primary: true), 'Asosiy karta oʻzgardi'.tr),
              ),
            ),
            Line(
              icon: Icons.speed_rounded,
              title: 'Kunlik limit'.tr,
              subtitle: card.dailyLimit == 0
                  ? 'Cheklanmagan'.tr
                  : money(card.dailyLimit, card.currency),
              chevron: true,
              onTap: () => _limit(context, card),
            ),
            Line(
              icon: Icons.palette_outlined,
              title: 'Nomi va dizayni'.tr,
              subtitle: '${card.title}, ${card.design.label.tr}',
              chevron: true,
              onTap: () => _look(context, card),
            ),
            Line(
              icon: Icons.delete_outline_rounded,
              title: 'Kartani olib tashlash'.tr,
              danger: true,
              onTap: () async {
                final yes = await confirm(
                  context,
                  title: 'Karta olib tashlansinmi?'.tr,
                  body: card.issued
                      ? 'Karta yopiladi va qayta tiklanmaydi.'.tr
                      : 'Karta faqat ilovadan oʻchadi, bankda ishlashda davom etadi.'.tr,
                  action: 'Olib tashlash'.tr,
                );
                if (!yes || !context.mounted) return;
                final nav = Navigator.of(context);
                try {
                  await store.api.removeCard(card.id);
                  nav.pop();
                  await store.refresh();
                } catch (e) {
                  if (context.mounted) toast(context, errorText(e));
                }
              },
            ),
          ],
        ),
        if (txns.isNotEmpty) ...[
          Heading(
            'Karta amallari'.tr,
            action: 'Hammasi'.tr,
            onAction: () => push(context, HistoryPage(cardId: id)),
          ),
          Group(
            children: [for (final t in txns) TxnLine(t, hide: store.hideBalance, showDay: true)],
          ),
        ],
      ],
    );
  }

  Future<void> _limit(BuildContext context, BankCard card) async {
    final ctl = TextEditingController(
      text: card.dailyLimit == 0 ? '' : money(card.dailyLimit, card.currency, unit: false),
    );
    final v = await sheet<int>(
      context,
      'Kunlik limit'.tr,
      (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AmountField(
            controller: ctl,
            card: null,
            label: 'Bir kunda koʻpi bilan'.tr,
            onChanged: () {},
          ),
          PrimaryButton('Saqlash'.tr, onTap: () => Navigator.pop(ctx, parseMoney(ctl.text))),
          const SizedBox(height: 10),
          QuietButton('Limitni olib tashlash'.tr, onTap: () => Navigator.pop(ctx, 0)),
        ],
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => ctl.dispose());
    if (v == null || !context.mounted) return;
    await _save(
      context,
      card.copyWith(dailyLimit: v),
      v == 0 ? 'Limit olib tashlandi'.tr : 'Limit saqlandi'.tr,
    );
  }

  Future<void> _look(BuildContext context, BankCard card) async {
    final name = TextEditingController(text: card.title);
    var design = card.design;
    final ok = await sheet<bool>(
      context,
      'Nomi va dizayni'.tr,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Field(label: 'Nomi'.tr, controller: name, maxLength: 24),
            DesignPicker(value: design, onChanged: (d) => set(() => design = d)),
            const SizedBox(height: 22),
            PrimaryButton('Saqlash'.tr, onTap: () => Navigator.pop(ctx, true)),
          ],
        ),
      ),
    );
    final title = name.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) => name.dispose());
    if (ok != true || !context.mounted) return;
    await _save(
      context,
      card.copyWith(title: title.isEmpty ? card.title : title, design: design),
      'Oʻzgarishlar saqlandi'.tr,
    );
  }
}

class _SecretsPage extends StatefulWidget {
  const _SecretsPage({required this.card});
  final BankCard card;
  @override
  State<_SecretsPage> createState() => _SecretsPageState();
}

class _SecretsPageState extends State<_SecretsPage> {
  late final _f = context.read<AppStore>().api.cardSecrets(widget.card.id);
  Timer? _close;

  @override
  void initState() {
    super.initState();
    unawaited(ScreenGuard.secure(true));
    _close = Timer(const Duration(minutes: 1), () {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _close?.cancel();
    unawaited(ScreenGuard.secure(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Rekvizitlar'.tr,
    children: [
      FutureBuilder<CardSecrets>(
        future: _f,
        builder: (context, s) {
          if (s.hasError) return Note(errorText(s.error!), icon: Icons.error_outline_rounded);
          if (!s.hasData) {
            return const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final d = s.data!;
          final number = GroupFormatter.apply(d.number, const [4, 4, 4, 4]);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Group(
                inset: 20,
                children: [
                  _Secret('Karta raqami'.tr, number, copy: d.number),
                  _Secret('Amal qilish muddati'.tr, d.expiry),
                  _Secret('CVV'.tr, d.cvv),
                ],
              ),
              const SizedBox(height: 14),
              Note('Bu maʼlumotni hech kimga aytmang. Sahifa bir daqiqadan keyin yopiladi.'.tr),
            ],
          );
        },
      ),
    ],
  );
}

class _Secret extends StatelessWidget {
  const _Secret(this.label, this.value, {this.copy});
  final String label;
  final String value;
  final String? copy;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 14, 8, 14),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: context.t.labelSmall),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: wide(18, color: context.c.ink)),
              ),
            ],
          ),
        ),
        if (copy != null)
          IconButton(
            tooltip: 'Nusxa olish'.tr,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: copy!));
              if (context.mounted) toast(context, 'Karta raqami nusxalandi'.tr);
            },
            icon: Icon(Icons.copy_rounded, color: context.c.goldInk, size: 21),
          ),
      ],
    ),
  );
}
