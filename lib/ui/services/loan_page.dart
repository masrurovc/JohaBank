import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../data/rules.dart';
import '../../state/app_store.dart';
import '../profile/kyc_page.dart';
import '../transfer/order_flow.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';
import '../widgets/pin.dart';
import '../widgets/txn.dart';
import 'deposits_page.dart';

class LoanPage extends StatefulWidget {
  const LoanPage({super.key});
  @override
  State<LoanPage> createState() => _LoanPageState();
}

class _LoanPageState extends State<LoanPage> {
  double _amount = 10;
  int _months = 12;
  bool _busy = false;
  String? _toId;

  Future<void> _take(AppStore store, BankCard to) async {
    if (!await authorize(context, 'Kredit shartnomasini imzolash'.tr)) return;
    setState(() => _busy = true);
    try {
      await store.run((a) => a.takeLoan(_amount.round() * 100000000, _months, to.id));
      if (mounted) toast(context, 'Kredit kartangizga tushdi'.tr);
    } catch (e) {
      if (mounted) toast(context, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final loan = store.data.loans.firstOrNull;
    if (loan != null) return _Active(loan: loan);

    final verified = store.data.profile.kyc == KycStatus.verified;
    final cards = store.cards.where((c) => c.currency == Currency.uzs && !c.frozen).toList();
    final to = cards.where((c) => c.id == _toId).firstOrNull ?? cards.firstOrNull;
    final sum = _amount.round() * 100000000;
    final monthly = annuity(sum, _months, loanRate);

    return Screen(
      title: 'Kredit'.tr,
      bottom: verified
          ? PrimaryButton(
              'Kredit olish'.tr,
              busy: _busy,
              onTap: to == null ? null : () => _take(store, to),
            )
          : PrimaryButton(
              'Identifikatsiyadan oʻtish'.tr,
              onTap: store.data.profile.kyc == KycStatus.pending
                  ? null
                  : () => push(context, const KycPage()),
            ),
      children: [
        Text('Oylik toʻlov'.tr, style: context.t.bodyMedium?.copyWith(color: context.c.ink2)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(money(monthly, Currency.uzs), style: context.t.displaySmall),
        ),
        Heading('Summa'.tr),
        Text(money(sum, Currency.uzs), style: context.t.titleLarge),
        Slider(
          value: _amount,
          min: 1,
          max: 50,
          divisions: 49,
          semanticFormatterCallback: (v) => money(v.round() * 100000000, Currency.uzs),
          onChanged: (v) => setState(() => _amount = v),
        ),
        Heading('Muddat'.tr, top: 12),
        TagRow(
          children: [
            for (final m in const [6, 12, 18, 24, 36])
              ChoiceTag(
                '{m} oy'.trp({'m': m}),
                selected: _months == m,
                onTap: () => setState(() => _months = m),
              ),
          ],
        ),
        const SizedBox(height: 24),
        CardPicker(
          label: 'Pul tushadigan karta'.tr,
          cards: cards,
          value: to,
          onChanged: (c) => setState(() => _toId = c.id),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: context.c.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Pair('Yillik foiz'.tr, percent(loanRate)),
              Pair('Ortiqcha toʻlov'.tr, money(monthly * _months - sum, Currency.uzs)),
              Pair('Jami qaytarasiz'.tr, money(monthly * _months, Currency.uzs), strong: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Note(
          'Kreditni litsenziyali hamkor bank beradi va qarorni ham u chiqaradi. Hozir hammasi sinov.'
              .tr,
        ),
      ],
    );
  }
}

class _Active extends StatefulWidget {
  const _Active({required this.loan});
  final Loan loan;
  @override
  State<_Active> createState() => _ActiveState();
}

class _ActiveState extends State<_Active> {
  final _amount = TextEditingController();
  String? _fromId;

  @override
  void initState() {
    super.initState();
    final l = widget.loan;
    _amount.text = money(l.left < l.monthly ? l.left : l.monthly, Currency.uzs, unit: false);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.loan;
    final store = context.watch<AppStore>();
    final cards = store.cards.where((c) => c.currency == Currency.uzs && !c.frozen).toList();
    final from = cards.where((c) => c.id == _fromId).firstOrNull ?? cards.firstOrNull;
    final amount = parseMoney(_amount.text);
    final total = l.monthly * l.months;
    return Screen(
      title: 'Mening kreditim'.tr,
      bottom: PrimaryButton(
        'Kreditni toʻlash'.tr,
        onTap: from == null || amount == 0 || amount > from.balance || amount > l.left
            ? null
            : () => push(
                context,
                ConfirmPage(
                  order: Order(
                    kind: OrderKind.loanPay,
                    fromCardId: from.id,
                    amount: amount,
                    title: 'Kredit toʻlovi',
                    subtitle: 'Kredit',
                    targetId: l.id,
                    category: Category.loan,
                  ),
                ),
              ),
      ),
      children: [
        Text('Qolgan qarz'.tr, style: context.t.bodyMedium?.copyWith(color: context.c.ink2)),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(money(l.left, Currency.uzs), style: context.t.displaySmall),
        ),
        const SizedBox(height: 14),
        Meter(1 - l.left / total, height: 8),
        const SizedBox(height: 10),
        Text(
          'Oylik toʻlov {s}, {m} oy'.trp({'s': money(l.monthly, Currency.uzs), 'm': l.months}),
          style: context.t.bodySmall,
        ),
        const SizedBox(height: 28),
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
          error: amount > l.left
              ? 'Qolgan qarz {max}'.trp({'max': money(l.left, Currency.uzs)})
              : null,
        ),
      ],
    );
  }
}
