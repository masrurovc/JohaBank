import 'dart:async';

import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/money.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';
import 'order_flow.dart';
import 'qr_pages.dart';

enum _Way { card, phone, own }

class TransferPage extends StatefulWidget {
  const TransferPage({super.key, this.phone, this.amount, this.fromCardId});

  /// QR koddan kelgan qiymatlar.
  final String? phone;
  final int? amount;
  final String? fromCardId;
  @override
  State<TransferPage> createState() => _TransferPageState();
}

class _TransferPageState extends State<TransferPage> {
  late _Way _way = widget.phone != null ? _Way.phone : _Way.card;
  late final _phone = TextEditingController(
    text: GroupFormatter.apply(widget.phone ?? '', const [2, 3, 2, 2]),
  );
  final _card = TextEditingController();
  late final _amount = TextEditingController(
    text: widget.amount == null ? '' : money(widget.amount!, Currency.uzs, unit: false),
  );
  final _note = TextEditingController();
  BankCard? _from;
  BankCard? _to;
  Recipient? _recipient;
  String? _error;
  bool _searching = false;
  int _query = 0;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppStore>();
    _from = widget.fromCardId == null ? null : s.cardById(widget.fromCardId!);
    _from ??= _soum(s).firstOrNull;
    if (widget.phone != null) unawaited(_find());
  }

  @override
  void dispose() {
    for (final c in [_phone, _card, _amount, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  List<BankCard> _soum(AppStore s) =>
      s.cards.where((c) => c.currency == Currency.uzs && !c.frozen).toList()
        ..sort((a, b) => (b.primary ? 1 : 0) - (a.primary ? 1 : 0));

  Future<void> _find() async {
    final id = ++_query;
    final raw = _way == _Way.card ? _card.text : _phone.text;
    final full = digitsOf(raw).length == (_way == _Way.card ? 16 : 9);
    setState(() {
      _recipient = null;
      _error = null;
      _searching = full;
    });
    if (!full) return;
    try {
      final api = context.read<AppStore>().api;
      final r = await (_way == _Way.card ? api.findByCard(raw) : api.findByPhone(raw));
      // Raqam oʻzgargan boʻlsa eski javob tashlanadi.
      if (mounted && id == _query) setState(() => _recipient = r);
    } catch (e) {
      if (mounted && id == _query) setState(() => _error = errorText(e));
    } finally {
      if (mounted && id == _query) setState(() => _searching = false);
    }
  }

  void _next() {
    final amount = parseMoney(_amount.text);
    final Order order;
    if (_way == _Way.own) {
      order = Order(
        kind: _from!.currency == _to!.currency ? OrderKind.own : OrderKind.exchange,
        fromCardId: _from!.id,
        amount: amount,
        title: _to!.title,
        subtitle: _to!.masked,
        targetId: _to!.id,
        note: _note.text.trim(),
      );
    } else {
      order = Order(
        kind: _way == _Way.card ? OrderKind.card : OrderKind.phone,
        fromCardId: _from!.id,
        amount: amount,
        title: _recipient!.name,
        subtitle: _recipient!.masked,
        targetId: _recipient!.token,
        note: _note.text.trim(),
      );
    }
    push(context, ConfirmPage(order: order));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final own = _way == _Way.own;
    final sources = own ? store.cards.where((c) => !c.frozen).toList() : _soum(store);
    final targets = store.cards.where((c) => c.id != _from?.id && !c.frozen).toList();
    if (own && (_to == null || _to!.id == _from?.id)) _to = targets.firstOrNull;
    final amount = parseMoney(_amount.text);
    final ready =
        _from != null &&
        amount > 0 &&
        amount <= _from!.balance &&
        (own ? _to != null : _recipient != null);

    return Screen(
      title: 'Pul oʻtkazish'.tr,
      actions: [
        IconButton(
          tooltip: 'QR skaner'.tr,
          onPressed: () =>
              Navigator.of(context)
                  .pushReplacement(MaterialPageRoute<void>(builder: (_) => const ScanPage())),
          icon: const Icon(Icons.qr_code_scanner_rounded),
        ),
      ],
      bottom: PrimaryButton('Davom etish'.tr, onTap: ready ? _next : null),
      children: [
        TagRow(
          children: [
            for (final (w, label) in [
              (_Way.card, 'Karta raqamiga'.tr),
              (_Way.phone, 'Telefon raqamiga'.tr),
              (_Way.own, 'Oʻz kartamga'.tr),
            ])
              ChoiceTag(
                label,
                selected: _way == w,
                onTap: () {
                  setState(() {
                    _way = w;
                    if (w != _Way.own && _from?.currency != Currency.uzs) {
                      _from = _soum(store).firstOrNull;
                    }
                  });
                  unawaited(_find());
                },
              ),
          ],
        ),
        const SizedBox(height: 22),
        if (_way == _Way.card)
          Field(
            label: 'Oluvchining karta raqami'.tr,
            controller: _card,
            hint: '8600 0000 0000 0000',
            keyboard: TextInputType.number,
            formatters: const [
              GroupFormatter([4, 4, 4, 4]),
            ],
            onChanged: (_) => _find(),
            error: _error,
            suffix: _Spinner(_searching),
          ),
        if (_way == _Way.phone)
          Field(
            label: 'Oluvchining telefon raqami'.tr,
            controller: _phone,
            prefix: '+998',
            hint: '90 123 45 67',
            keyboard: TextInputType.phone,
            formatters: const [
              GroupFormatter([2, 3, 2, 2]),
            ],
            onChanged: (_) => _find(),
            error: _error,
            suffix: _Spinner(_searching),
          ),
        if (Brand.demo && _way == _Way.card && _card.text.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: QuietButton(
              'Sinov raqamini toʻldirish'.tr,
              onTap: () {
                _card.text = '9860 1234 5678 9015';
                unawaited(_find());
              },
            ),
          ),
        if (!own && _recipient != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Group(
              children: [
                Line(
                  icon: Icons.person_rounded,
                  title: _recipient!.name,
                  subtitle: [
                    if (_recipient!.network != null) _recipient!.network!.label,
                    _recipient!.masked,
                  ].join(' '),
                ),
              ],
            ),
          ),
        CardPicker(
          label: 'Qayerdan'.tr,
          cards: sources,
          value: _from,
          onChanged: (c) => setState(() => _from = c),
        ),
        if (own)
          CardPicker(
            label: 'Qayerga'.tr,
            cards: targets,
            value: _to,
            onChanged: (c) => setState(() => _to = c),
          ),
        AmountField(
          controller: _amount,
          card: _from,
          onChanged: () => setState(() {}),
          presets: _from?.currency == Currency.uzs
              ? const [50000, 100000, 200000, 500000, 1000000]
              : const [],
          helper: switch (_way) {
            _Way.card => 'Komissiya 0,5%'.tr,
            _Way.phone => 'Ilova ichida bepul'.tr,
            _Way.own => 'Oʻz kartalaringiz orasida bepul'.tr,
          },
        ),
        Field(
          label: 'Izoh (ixtiyoriy)'.tr,
          controller: _note,
          hint: 'Masalan: tushlik uchun'.tr,
          caps: TextCapitalization.sentences,
          maxLength: 60,
        ),
      ],
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner(this.on);
  final bool on;
  @override
  Widget build(BuildContext context) => on
      ? const Padding(
          padding: EdgeInsets.all(14),
          child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
        )
      : const SizedBox.shrink();
}
