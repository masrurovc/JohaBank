import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/catalog.dart';
import '../../state/app_store.dart';
import '../services/deposits_page.dart';
import '../services/loan_page.dart';
import '../widgets/kit.dart';
import '../widgets/txn.dart';
import 'pay_page.dart';

class PaymentsPage extends StatefulWidget {
  const PaymentsPage({super.key});
  @override
  State<PaymentsPage> createState() => _PaymentsPageState();
}

class _PaymentsPageState extends State<PaymentsPage> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final q = _search.text.trim().toLowerCase();
    final found = q.isEmpty
        ? const <Service>[]
        : services
              .where(
                (s) =>
                    s.name.tr.toLowerCase().contains(q) ||
                    s.group.label.tr.toLowerCase().contains(q),
              )
              .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('Toʻlovlar'.tr),
        titleSpacing: gutter,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Field(
            label: 'Xizmatni qidirish'.tr,
            controller: _search,
            hint: 'Masalan: gaz, Beeline'.tr,
            onChanged: (_) => setState(() {}),
            suffix: q.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Tozalash'.tr,
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
          ),
          if (q.isNotEmpty)
            found.isEmpty
                ? Empty(
                    icon: Icons.search_off_rounded,
                    title: 'Bunday xizmat topilmadi'.tr,
                    body: 'Nomini boshqacha yozib koʻring.'.tr,
                  )
                : _ServiceList(found)
          else ...[
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: .95,
              children: [
                for (final g in ServiceGroup.values)
                  _GroupTile(
                    icon: groupIcon(g),
                    label: g.label.tr,
                    onTap: () {
                      final list = services.where((s) => s.group == g).toList();
                      push(
                        context,
                        list.length == 1
                            ? PayPage(service: list.first)
                            : GroupPage(group: g, list: list),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Group(
              children: [
                Line(
                  icon: Icons.redeem_rounded,
                  title: 'Keshbek'.tr,
                  subtitle: 'Har toʻlovdan 1% qaytadi'.tr,
                  trailing: Text(
                    money(store.data.cashback, Currency.uzs),
                    style: context.t.titleMedium,
                  ),
                  onTap: () => _cashback(context, store),
                ),
                Line(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Omonatlar'.tr,
                  subtitle: 'Hamkor bankda, yillik 23% gacha'.tr,
                  chevron: true,
                  onTap: () => push(context, const DepositsPage()),
                ),
                Line(
                  icon: Icons.request_quote_outlined,
                  title: 'Kredit'.tr,
                  subtitle: 'Hamkor bankdan, onlayn ariza'.tr,
                  chevron: true,
                  onTap: () => push(context, const LoanPage()),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _cashback(BuildContext context, AppStore store) async {
    final card = store.cards.where((c) => c.currency == Currency.uzs).firstOrNull;
    if (store.data.cashback <= 0 || card == null) {
      toast(context, 'Keshbek hali yigʻilmagan'.tr);
      return;
    }
    final yes = await confirm(
      context,
      title: 'Keshbek kartaga oʻtkazilsinmi?'.tr,
      body: '{s} {c} kartasiga tushadi.'.trp({
        's': money(store.data.cashback, Currency.uzs),
        'c': card.masked,
      }),
      action: 'Kartaga oʻtkazish'.tr,
      danger: false,
    );
    if (!yes || !context.mounted) return;
    try {
      await store.run((a) => a.withdrawCashback(card.id));
      if (context.mounted) toast(context, 'Keshbek kartaga oʻtkazildi'.tr);
    } catch (e) {
      if (context.mounted) toast(context, errorText(e));
    }
  }
}

class _GroupTile extends StatelessWidget {
  const _GroupTile({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: context.c.surface,
    borderRadius: leaf(24),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: context.c.goldInk, size: 28),
            const Spacer(),
            Text(label, maxLines: 2, style: context.t.labelMedium),
          ],
        ),
      ),
    ),
  );
}

class _ServiceList extends StatelessWidget {
  const _ServiceList(this.list);
  final List<Service> list;
  @override
  Widget build(BuildContext context) => Group(
    children: [
      for (final s in list)
        Line(
          icon: groupIcon(s.group),
          title: s.name.tr,
          subtitle: s.group.label.tr,
          chevron: true,
          onTap: () => push(context, PayPage(service: s)),
        ),
    ],
  );
}

class GroupPage extends StatelessWidget {
  const GroupPage({super.key, required this.group, required this.list});
  final ServiceGroup group;
  final List<Service> list;
  @override
  Widget build(BuildContext context) => Screen(
    title: group.label.tr,
    children: [
      if (group == ServiceGroup.mobile) ...[
        QuietButton(
          'Raqam boʻyicha toʻlash'.tr,
          icon: Icons.dialpad_rounded,
          onTap: () => push(context, const PayPage()),
        ),
        const SizedBox(height: 14),
      ],
      Group(
        children: [
          for (final s in list)
            Line(
              icon: groupIcon(s.group),
              title: s.name.tr,
              chevron: true,
              onTap: () => push(context, PayPage(service: s)),
            ),
        ],
      ),
    ],
  );
}
