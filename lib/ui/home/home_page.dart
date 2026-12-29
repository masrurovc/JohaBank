import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../cards/add_card_page.dart';
import '../cards/card_page.dart';
import '../history/analytics_page.dart';
import '../profile/kyc_page.dart';
import '../profile/notices_page.dart';
import '../services/exchange_page.dart';
import '../services/savings_page.dart';
import '../transfer/order_flow.dart';
import '../transfer/qr_pages.dart';
import '../transfer/transfer_page.dart';
import '../widgets/bank_card.dart';
import '../widgets/kit.dart';
import '../widgets/txn.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.onSeeHistory, required this.onSeePayments});
  final VoidCallback onSeeHistory;
  final VoidCallback onSeePayments;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final d = store.data;
    final hide = store.hideBalance;
    final c = context.c;
    final month = DateTime.now();
    final spent = store.spendingIn(month).values.fold(0, (a, b) => a + b);

    return RefreshIndicator(
      onRefresh: store.refresh,
      color: c.goldInk,
      backgroundColor: c.raised,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _Header(
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TopBar(profile: d.profile, unread: store.unread),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(gutter, 18, gutter, 0),
                      child: Text(
                        'Hamma kartalarda'.tr,
                        style: context.t.bodyMedium?.copyWith(color: c.ink2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: gutter, right: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                hide ? '••••••••' : money(store.totalUzs, Currency.uzs),
                                style: context.t.displaySmall,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => push(context, const AddCardPage()),
                            tooltip: 'Karta qoʻshish'.tr,
                            icon: Icon(Icons.add_card_rounded, color: c.goldInk, size: 23),
                          ),
                          IconButton(
                            onPressed: store.toggleBalance,
                            tooltip: hide ? 'Qoldiqni koʻrsatish'.tr : 'Qoldiqni yashirish'.tr,
                            icon: Icon(
                              hide ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                              color: c.ink2,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 186,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: gutter),
                        itemCount: store.cards.length + 1,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, i) => i == store.cards.length
                            ? const _AddCard()
                            : CardFace(
                                store.cards[i],
                                hideBalance: hide,
                                onTap: () => push(context, CardPage(id: store.cards[i].id)),
                              ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _Quick(
                            Icons.arrow_outward_rounded,
                            'Pul oʻtkazish'.tr,
                            () => push(context, const TransferPage()),
                            first: true,
                          ),
                          _Quick(
                            Icons.qr_code_2_rounded,
                            'Pul olish'.tr,
                            () => push(context, const MyQrPage()),
                          ),
                          _Quick(
                            Icons.currency_exchange_rounded,
                            'Ayirboshlash'.tr,
                            () => push(context, const ExchangePage()),
                          ),
                          _Quick(
                            Icons.savings_outlined,
                            'Jamgʻarma'.tr,
                            () => push(context, const SavingsPage()),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(gutter, 24, gutter, 32),
            sliver: SliverList.list(
              children: [
                if (d.profile.kyc != KycStatus.verified) ...[
                  _KycCard(status: d.profile.kyc),
                  const SizedBox(height: 12),
                ],
                Material(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: Line(
                    icon: Icons.bar_chart_rounded,
                    title: '{m} oyi xarajatlari'.trp({'m': monthName(month)}),
                    subtitle: hide ? '••••••' : money(spent, Currency.uzs),
                    chevron: true,
                    onTap: () => push(context, const AnalyticsPage()),
                  ),
                ),
                if (d.templates.isNotEmpty) ...[
                  Heading('Andozalar'.tr),
                  SizedBox(
                    height: 116,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      itemCount: d.templates.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) => _TemplateTile(d.templates[i]),
                    ),
                  ),
                ],
                Heading('Oxirgi amallar'.tr, action: 'Hammasi'.tr, onAction: onSeeHistory),
                if (d.txns.isEmpty)
                  Empty(
                    icon: Icons.receipt_long_outlined,
                    title: 'Hali amal yoʻq'.tr,
                    body: 'Birinchi toʻlov yoki oʻtkazmangiz shu yerda koʻrinadi.'.tr,
                  )
                else
                  Group(
                    children: [
                      for (final t in d.txns.take(6)) TxnLine(t, hide: hide, showDay: true),
                    ],
                  ),
                Heading('Valyuta kursi'.tr),
                Group(
                  inset: 20,
                  children: [
                    for (final r in d.rates)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        child: Row(
                          children: [
                            Expanded(child: Text(r.currency.code, style: context.t.titleMedium)),
                            _RateCell('Olish'.tr, r.buy),
                            const SizedBox(width: 24),
                            _RateCell('Sotish'.tr, r.sell),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RateCell extends StatelessWidget {
  const _RateCell(this.label, this.value);
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(label, style: context.t.labelSmall),
      const SizedBox(height: 3),
      Text(
        money(value, Currency.uzs, unit: false),
        style: context.t.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ],
  );
}

/// Tepadagi lojuvard maydon pastki cheti yoy bilan tugaydi: logodagi oltin chiziq.
class _Header extends StatelessWidget {
  const _Header({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _HeaderPainter(context.c),
    child: Padding(padding: const EdgeInsets.only(bottom: 54), child: child),
  );
}

class _HeaderPainter extends CustomPainter {
  const _HeaderPainter(this.c);
  final JohaColors c;
  @override
  void paint(Canvas canvas, Size s) {
    final edge = Path()
      ..moveTo(0, s.height - 32)
      ..cubicTo(s.width * .34, s.height + 4, s.width * .74, s.height + 4, s.width, s.height - 44);
    final area = Path.from(edge)
      ..lineTo(s.width, 0)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.bg, c.dusk],
        ).createShader(Offset.zero & s),
    );
    canvas.drawPath(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = LinearGradient(
          colors: [c.gold.withValues(alpha: 0), c.gold, c.gold.withValues(alpha: .1)],
          stops: const [.1, .68, 1],
        ).createShader(Offset.zero & s),
    );
  }

  @override
  bool shouldRepaint(_HeaderPainter o) => o.c != c;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.profile, required this.unread});
  final Profile profile;
  final int unread;
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(gutter, 10, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              profile.firstName.isEmpty
                  ? Brand.name
                  : 'Salom, {name}'.trp({'name': profile.firstName}),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.t.titleMedium,
            ),
          ),
          if (Brand.demo)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: c.raised, borderRadius: leaf(12)),
              child: Text('Sinov rejimi'.tr, style: context.t.labelSmall),
            ),
          IconButton(
            tooltip: 'Bildirishnomalar'.tr,
            onPressed: () => push(context, const NoticesPage()),
            icon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: c.gold,
              textColor: JohaColors.night,
              label: Text(unread > 9 ? '9+' : '$unread'),
              child: Icon(Icons.notifications_none_rounded, color: c.ink, size: 26),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddCard extends StatelessWidget {
  const _AddCard();
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: 132,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: c.line, width: 1.4),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => push(context, const AddCardPage()),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_card_rounded, color: c.goldInk, size: 30),
              const SizedBox(height: 12),
              Text('Karta qoʻshish'.tr, textAlign: TextAlign.center, style: context.t.labelMedium),
            ],
          ),
        ),
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick(this.icon, this.label, this.onTap, {this.first = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool first;
  @override
  Widget build(BuildContext context) => Expanded(
    child: InkResponse(
      onTap: onTap,
      radius: 52,
      child: Column(
        children: [
          LeafIcon(icon, size: 56, filled: first),
          const SizedBox(height: 9),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: context.t.labelSmall?.copyWith(color: context.c.ink),
          ),
        ],
      ),
    ),
  );
}

class _KycCard extends StatelessWidget {
  const _KycCard({required this.status});
  final KycStatus status;
  @override
  Widget build(BuildContext context) => Material(
    color: context.c.surface,
    borderRadius: BorderRadius.circular(20),
    clipBehavior: Clip.antiAlias,
    child: status == KycStatus.pending
        ? Line(
            leading: const SizedBox.square(
              dimension: 42,
              child: Padding(
                padding: EdgeInsets.all(9),
                child: CircularProgressIndicator(strokeWidth: 2.6),
              ),
            ),
            title: 'Maʼlumotlaringiz tekshirilmoqda'.tr,
            subtitle: 'Odatda bir daqiqadan kam'.tr,
          )
        : Line(
            icon: Icons.verified_user_outlined,
            title: 'Identifikatsiyadan oʻting'.tr,
            subtitle: 'Limitlar oshadi, valyuta kartasi va kredit ochiladi'.tr,
            chevron: true,
            onTap: () => push(context, const KycPage()),
          ),
  );
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile(this.t);
  final Template t;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 136,
    child: Material(
      color: context.c.surface,
      borderRadius: leaf(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => repeatOrder(context, t.order),
        onLongPress: () async {
          final yes = await confirm(
            context,
            title: 'Andoza oʻchirilsinmi?'.tr,
            body: t.title,
            action: 'Oʻchirish'.tr,
          );
          if (yes && context.mounted) {
            await context.read<AppStore>().run((a) => a.removeTemplate(t.id));
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(categoryIcon(t.order.category), color: context.c.goldInk, size: 22),
              const Spacer(),
              Text(
                t.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.t.labelMedium,
              ),
              const SizedBox(height: 3),
              Text(money(t.order.amount, Currency.uzs), style: context.t.labelSmall),
            ],
          ),
        ),
      ),
    ),
  );
}
