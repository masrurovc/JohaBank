import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/money.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../auth/auth_flow.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';

class AddCardPage extends StatelessWidget {
  const AddCardPage({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Karta qoʻshish'.tr,
    children: [
      Group(
        children: [
          Line(
            icon: Icons.link_rounded,
            title: 'Mavjud kartani ulash'.tr,
            subtitle: 'Uzcard, Humo, Visa yoki Mastercard, istalgan bankdan'.tr,
            chevron: true,
            onTap: () => push(context, const LinkCardPage()),
          ),
          Line(
            icon: Icons.add_card_rounded,
            title: 'Yangi Joha Card ochish'.tr,
            subtitle: 'Virtual karta, bir daqiqada tayyor'.tr,
            chevron: true,
            onTap: () => push(context, const IssueCardPage()),
          ),
        ],
      ),
    ],
  );
}

class DesignPicker extends StatelessWidget {
  const DesignPicker({super.key, required this.value, required this.onChanged});
  final CardDesign value;
  final ValueChanged<CardDesign> onChanged;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final d in CardDesign.values)
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Semantics(
            button: true,
            selected: d == value,
            label: d.label.tr,
            child: GestureDetector(
              onTap: () => onChanged(d),
              child: Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  borderRadius: leaf(18),
                  border: Border.all(
                    color: d == value ? context.c.goldInk : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: leaf(13),
                    border: Border.all(color: context.c.line),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [CardLook.of(d).from, CardLook.of(d).to],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class LinkCardPage extends StatefulWidget {
  const LinkCardPage({super.key});
  @override
  State<LinkCardPage> createState() => _LinkCardPageState();
}

class _LinkCardPageState extends State<LinkCardPage> {
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _expiryFocus = FocusNode();
  CardDesign _design = CardDesign.zumrad;
  String? _numberError;
  String? _expiryError;
  bool _busy = false;

  @override
  void dispose() {
    _number.dispose();
    _expiry.dispose();
    _expiryFocus.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    setState(() => _busy = true);
    try {
      final t = await context.read<AppStore>().api.beginLinkCard(_number.text, _expiry.text);
      if (mounted) {
        push(
          context,
          _LinkCodePage(ticket: t, design: _design, number: _number.text, expiry: _expiry.text),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _numberError = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fillDemo() => setState(() {
    // Hech qaysi bankka tegishli boʻlmagan, faqat nazorat raqami toʻgʻri raqam.
    _number.text = '8600 1234 5678 9012';
    _expiry.text = '12/${(DateTime.now().year + 3) % 100}';
    _numberError = null;
    _expiryError = null;
  });

  @override
  Widget build(BuildContext context) {
    final d = digitsOf(_number.text);
    final net = networkOf(d);
    final full = d.length == 16;
    final badNumber = full && (!luhnValid(d) || net == null);
    final badExpiry =
        digitsOf(_expiry.text).length == 4 && !expiryValid(_expiry.text, DateTime.now());
    return Screen(
      title: 'Kartani ulash'.tr,
      bottom: PrimaryButton(
        'Davom etish'.tr,
        busy: _busy,
        onTap: full && !badNumber && expiryValid(_expiry.text, DateTime.now()) ? _next : null,
      ),
      children: [
        CardFace(
          BankCard(
            id: '',
            title: net?.label ?? 'Yangi karta'.tr,
            network: net ?? CardNetwork.uzcard,
            first6: d.padRight(6, '•').substring(0, 6),
            last4: full ? d.substring(12) : '••••',
            expiry: _expiry.text.isEmpty ? '••/••' : _expiry.text,
            balance: 0,
            currency: Currency.uzs,
            design: _design,
            issued: false,
          ),
          balance: false,
        ),
        const SizedBox(height: 18),
        DesignPicker(value: _design, onChanged: (v) => setState(() => _design = v)),
        const SizedBox(height: 24),
        Field(
          label: 'Karta raqami'.tr,
          controller: _number,
          hint: '8600 0000 0000 0000',
          keyboard: TextInputType.number,
          formatters: const [
            GroupFormatter([4, 4, 4, 4]),
          ],
          error:
              _numberError ??
              (badNumber ? 'Karta raqami notoʻgʻri. Raqamlarni tekshiring'.tr : null),
          onChanged: (v) {
            setState(() => _numberError = null);
            if (digitsOf(v).length == 16) _expiryFocus.requestFocus();
          },
        ),
        Field(
          label: 'Amal qilish muddati'.tr,
          controller: _expiry,
          focusNode: _expiryFocus,
          hint: 'OO/YY'.tr,
          keyboard: TextInputType.number,
          formatters: const [ExpiryFormatter()],
          error: _expiryError ?? (badExpiry ? 'Karta muddati notoʻgʻri yoki oʻtgan'.tr : null),
          onChanged: (_) => setState(() => _expiryError = null),
        ),
        if (Brand.demo) ...[
          Note(
            'Sinov versiyasi: haqiqiy karta raqamingizni kiritmang. Quyidagi tugma sinov kartasini toʻldiradi.'
                .tr,
          ),
          const SizedBox(height: 10),
          QuietButton('Sinov kartasini toʻldirish'.tr, onTap: _fillDemo),
        ],
      ],
    );
  }
}

class _LinkCodePage extends StatefulWidget {
  const _LinkCodePage({
    required this.ticket,
    required this.design,
    required this.number,
    required this.expiry,
  });
  final String ticket;
  final CardDesign design;
  final String number;
  final String expiry;
  @override
  State<_LinkCodePage> createState() => _LinkCodePageState();
}

class _LinkCodePageState extends State<_LinkCodePage> {
  late String _ticket = widget.ticket;
  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    return Screen(
      children: [
        Text('Bank yuborgan kod'.tr, style: context.t.headlineSmall),
        const SizedBox(height: 10),
        Text(
          'Kod kartaga ulangan telefon raqamiga keladi.'.tr,
          style: context.t.bodyMedium?.copyWith(color: context.c.ink2),
        ),
        const SizedBox(height: 28),
        CodeEntry(
          onCode: (code) async {
            final nav = Navigator.of(context);
            final messenger = context;
            await store.run((a) => a.confirmLinkCard(_ticket, code, widget.design));
            if (messenger.mounted) toast(messenger, 'Karta qoʻshildi'.tr);
            nav.popUntil((r) => r.isFirst);
          },
          onResend: () async =>
              _ticket = await store.api.beginLinkCard(widget.number, widget.expiry),
        ),
      ],
    );
  }
}

class IssueCardPage extends StatefulWidget {
  const IssueCardPage({super.key});
  @override
  State<IssueCardPage> createState() => _IssueCardPageState();
}

class _IssueCardPageState extends State<IssueCardPage> {
  CardDesign _design = CardDesign.oltin;
  CardNetwork _net = CardNetwork.humo;
  bool _busy = false;
  String? _error;

  Future<void> _issue() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final nav = Navigator.of(context);
    try {
      await context.read<AppStore>().run((a) => a.issueCard(_net, _design));
      if (mounted) toast(context, 'Karta tayyor'.tr);
      nav.popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final foreign = _net == CardNetwork.visa || _net == CardNetwork.mastercard;
    return Screen(
      title: 'Yangi Joha Card'.tr,
      bottom: PrimaryButton('Kartani ochish'.tr, busy: _busy, onTap: _issue),
      children: [
        CardFace(
          BankCard(
            id: '',
            title: Brand.cardName,
            network: _net,
            first6: '000000',
            last4: '••••',
            expiry: '••/••',
            balance: 0,
            currency: foreign ? Currency.usd : Currency.uzs,
            design: _design,
            issued: true,
          ),
          balance: false,
        ),
        const SizedBox(height: 18),
        DesignPicker(value: _design, onChanged: (v) => setState(() => _design = v)),
        Heading('Toʻlov tizimi'.tr),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final n in CardNetwork.values)
              IntrinsicWidth(
                child: ChoiceTag(
                  n.label,
                  selected: _net == n,
                  onTap: () => setState(() => _net = n),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          foreign
              ? 'Dollar hisobi. Xorijda va internetda ishlaydi. Identifikatsiya kerak.'.tr
              : 'Soʻm hisobi. Oʻzbekiston boʻylab ishlaydi.'.tr,
          style: context.t.bodyMedium?.copyWith(color: context.c.ink2),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Note(_error!, icon: Icons.error_outline_rounded),
        ],
      ],
    );
  }
}
