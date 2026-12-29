import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../transfer/order_flow.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';
import 'deposits_page.dart';

class SavingsPage extends StatelessWidget {
  const SavingsPage({super.key});

  Future<void> _create(BuildContext context) async {
    final name = TextEditingController();
    final sum = TextEditingController();
    final ok = await sheet<bool>(
      context,
      'Yangi maqsad'.tr,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) => Column(
          children: [
            Field(
              label: 'Nima uchun yigʻasiz?'.tr,
              controller: name,
              hint: 'Masalan: mashina'.tr,
              autofocus: true,
              maxLength: 30,
              caps: TextCapitalization.sentences,
              onChanged: (_) => set(() {}),
            ),
            AmountField(
              controller: sum,
              card: null,
              label: 'Qancha kerak'.tr,
              onChanged: () => set(() {}),
            ),
            PrimaryButton(
              'Maqsad yaratish'.tr,
              onTap: name.text.trim().isEmpty || parseMoney(sum.text) == 0
                  ? null
                  : () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    final title = name.text.trim();
    final target = parseMoney(sum.text);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      name.dispose();
      sum.dispose();
    });
    if (ok == true && context.mounted) {
      await context.read<AppStore>().run((a) => a.createGoal(title, target));
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = context.watch<AppStore>().data.goals;
    return Screen(
      title: 'Jamgʻarma'.tr,
      bottom: PrimaryButton('Maqsad yaratish'.tr, onTap: () => _create(context)),
      children: [
        if (goals.isEmpty)
          Empty(
            icon: Icons.flag_outlined,
            title: 'Maqsad qoʻying'.tr,
            body: 'Nimaga yigʻayotganingizni yozing va istagan paytda pul qoʻshib boring.'.tr,
          ),
        for (final g in goals)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Material(
              color: context.c.surface,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => push(context, GoalPage(id: g.id)),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(g.title.tr, style: context.t.titleMedium)),
                          Text('${(g.progress * 100).floor()}%', style: context.t.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Meter(g.progress, height: 8),
                      const SizedBox(height: 12),
                      Text(
                        '{a}, maqsad {b}'.trp({
                          'a': money(g.saved, Currency.uzs),
                          'b': money(g.target, Currency.uzs),
                        }),
                        style: context.t.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Group(
          children: [
            Line(
              icon: Icons.account_balance_wallet_outlined,
              title: 'Omonat ochish'.tr,
              subtitle: 'Pul foiz bilan oʻssin'.tr,
              chevron: true,
              onTap: () => push(context, const DepositsPage()),
            ),
          ],
        ),
      ],
    );
  }
}

class GoalPage extends StatefulWidget {
  const GoalPage({super.key, required this.id});
  final String id;
  @override
  State<GoalPage> createState() => _GoalPageState();
}

class _GoalPageState extends State<GoalPage> {
  final _amount = TextEditingController();
  String? _fromId;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final g = store.data.goals.where((g) => g.id == widget.id).firstOrNull;
    if (g == null) return const Scaffold();
    final cards = store.cards.where((c) => c.currency == Currency.uzs && !c.frozen).toList();
    final from = cards.where((c) => c.id == _fromId).firstOrNull ?? cards.firstOrNull;
    final amount = parseMoney(_amount.text);
    return Screen(
      title: g.title.tr,
      bottom: PrimaryButton(
        'Pul qoʻshish'.tr,
        onTap: from == null || amount == 0 || amount > from.balance
            ? null
            : () => push(
                context,
                ConfirmPage(
                  order: Order(
                    kind: OrderKind.goalIn,
                    fromCardId: from.id,
                    amount: amount,
                    title: g.title,
                    subtitle: 'Jamgʻarma',
                    targetId: g.id,
                    category: Category.savings,
                  ),
                ),
              ),
      ),
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(money(g.saved, Currency.uzs), style: context.t.displaySmall),
        ),
        const SizedBox(height: 14),
        Meter(g.progress, height: 8),
        const SizedBox(height: 10),
        Text(
          g.saved >= g.target
              ? 'Maqsadga yetdingiz'.tr
              : 'Yana {s} kerak'.trp({'s': money(g.target - g.saved, Currency.uzs)}),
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
          presets: const [50000, 100000, 500000, 1000000],
        ),
        QuietButton(
          'Maqsadni yopish'.tr,
          danger: true,
          onTap: from == null
              ? null
              : () async {
                  final yes = await confirm(
                    context,
                    title: 'Maqsad yopilsinmi?'.tr,
                    body: '{s} {c} kartasiga qaytadi.'.trp({
                      's': money(g.saved, Currency.uzs),
                      'c': from.masked,
                    }),
                    action: 'Yopish'.tr,
                  );
                  if (!yes || !context.mounted) return;
                  final nav = Navigator.of(context);
                  await store.api.closeGoal(g.id, from.id);
                  nav.pop();
                  await store.refresh();
                },
        ),
      ],
    );
  }
}
