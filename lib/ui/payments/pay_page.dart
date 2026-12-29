import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../core/validators.dart';
import '../../data/catalog.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../transfer/order_flow.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';

/// Xizmat uchun toʻlov. `service` berilmasa mobil operator raqamdan topiladi.
class PayPage extends StatefulWidget {
  const PayPage({super.key, this.service});
  final Service? service;
  @override
  State<PayPage> createState() => _PayPageState();
}

class _PayPageState extends State<PayPage> {
  final _account = TextEditingController();
  final _amount = TextEditingController();
  BankCard? _from;
  AccountInfo? _info;
  String? _error;
  bool _checking = false;

  Service? get _service => widget.service ?? operatorOf(digitsOf(_account.text));
  bool get _phone => widget.service?.phone ?? true;

  @override
  void initState() {
    super.initState();
    final cards = _cards(context.read<AppStore>());
    _from = cards.firstOrNull;
  }

  @override
  void dispose() {
    _account.dispose();
    _amount.dispose();
    super.dispose();
  }

  List<BankCard> _cards(AppStore s) =>
      s.cards.where((c) => c.currency == Currency.uzs && !c.frozen).toList()
        ..sort((a, b) => (b.primary ? 1 : 0) - (a.primary ? 1 : 0));

  bool get _accountOk {
    final s = _service;
    if (s == null) return false;
    final t = _account.text.trim();
    if (_phone) return digitsOf(t).length == 9;
    if (s.length > 0) return digitsOf(t).length == s.length;
    return t.length >= s.minLength;
  }

  String? get _accountError {
    if (_error != null) return _error;
    final d = digitsOf(_account.text);
    if (!_phone || d.length < 2) return null;
    final op = operatorOf(d);
    if (op == null) return 'Bu kod bilan operator topilmadi'.tr;
    final s = widget.service;
    if (s != null && op.id != s.id) {
      return 'Bu raqam {op} operatoriga tegishli'.trp({'op': op.name});
    }
    return null;
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final i = await context.read<AppStore>().api.lookupAccount(
        _service!.id,
        _account.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _info = i;
        if (i.balance < 0) _amount.text = money(-i.balance, Currency.uzs, unit: false);
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _next() {
    final s = _service!;
    push(
      context,
      ConfirmPage(
        order: Order(
          kind: OrderKind.service,
          fromCardId: _from!.id,
          amount: parseMoney(_amount.text),
          title: s.name,
          subtitle: s.group.label,
          targetId: s.id,
          account: _phone ? '+998 ${_account.text}' : _account.text.trim(),
          category: s.group.category,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = _service;
    final needsLookup = (widget.service?.lookup ?? false) && _info == null;
    final amount = parseMoney(_amount.text);
    final okAccount = _accountOk && _accountError == null;
    final numeric = _phone || (s?.length ?? 0) > 0;

    return Screen(
      title: widget.service?.name.tr ?? 'Mobil aloqa'.tr,
      bottom: needsLookup
          ? PrimaryButton(
              'Hisobni tekshirish'.tr,
              busy: _checking,
              onTap: okAccount ? _check : null,
            )
          : PrimaryButton(
              'Davom etish'.tr,
              onTap:
                  okAccount &&
                      _from != null &&
                      amount >= (s?.min ?? 1000) * 100 &&
                      amount <= _from!.balance
                  ? _next
                  : null,
            ),
      children: [
        const SizedBox(height: 6),
        Field(
          label: (widget.service?.fieldLabel ?? 'Telefon raqami').tr,
          controller: _account,
          prefix: _phone ? '+998' : null,
          hint: _phone ? '90 123 45 67' : widget.service?.hint.tr,
          autofocus: true,
          keyboard: numeric ? TextInputType.number : TextInputType.text,
          formatters: [
            if (_phone) const GroupFormatter([2, 3, 2, 2]),
            if (!_phone && numeric) ...[
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(s!.length),
            ],
          ],
          error: _accountError,
          helper: _phone && widget.service == null && s != null ? s.name : null,
          onChanged: (_) => setState(() {
            _info = null;
            _error = null;
          }),
        ),
        if (_info != null) ...[
          Group(
            children: [
              Line(
                icon: Icons.person_outline_rounded,
                title: _info!.owner,
                subtitle: _info!.balance < 0
                    ? 'Qarz {s}'.trp({'s': money(-_info!.balance, Currency.uzs)})
                    : 'Oldindan toʻlangan {s}'.trp({'s': money(_info!.balance, Currency.uzs)}),
              ),
            ],
          ),
          const SizedBox(height: 18),
        ],
        if (!needsLookup) ...[
          CardPicker(
            label: 'Qayerdan'.tr,
            cards: _cards(store),
            value: _from,
            onChanged: (c) => setState(() => _from = c),
          ),
          AmountField(
            controller: _amount,
            card: _from,
            onChanged: () => setState(() {}),
            presets: s?.presets ?? const [10000, 25000, 50000, 100000],
            helper: 'Komissiyasiz. Eng kami {s}'.trp({
              's': money((s?.min ?? 1000) * 100, Currency.uzs),
            }),
          ),
        ],
      ],
    );
  }
}
