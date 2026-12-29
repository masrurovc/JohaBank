import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import 'brand_art.dart';
import 'kit.dart';

class CardLook {
  const CardLook(this.from, this.to, this.ink, this.mark);
  final Color from;
  final Color to;
  final Color ink;

  /// null: oltin kontur.
  final Color? mark;

  static CardLook of(CardDesign d) => switch (d) {
    CardDesign.tun => const CardLook(Color(0xFF16225C), Color(0xFF070D2B), JohaColors.ivory, null),
    CardDesign.oltin => const CardLook(
      Color(0xFFF3D595),
      Color(0xFFBE8A44),
      JohaColors.night,
      Color(0x33402400),
    ),
    CardDesign.zumrad => const CardLook(
      Color(0xFF0F5C4A),
      Color(0xFF062A24),
      JohaColors.ivory,
      Color(0x3D8FE3C4),
    ),
    CardDesign.anor => const CardLook(
      Color(0xFF7C1838),
      Color(0xFF35081C),
      JohaColors.ivory,
      Color(0x40FFB3A6),
    ),
    CardDesign.marvarid => const CardLook(
      Color(0xFFFFFFFF),
      Color(0xFFD5D9E8),
      JohaColors.night,
      Color(0x1F0A1236),
    ),
  };
}

/// Karta yuzi. Logo belgisi oʻng chetdan chiqib turadi, har karta uchun oʻz rangida.
class CardFace extends StatelessWidget {
  const CardFace(this.card, {super.key, this.hideBalance = false, this.onTap, this.balance = true});
  final BankCard card;
  final bool hideBalance;
  final VoidCallback? onTap;
  final bool balance;

  @override
  Widget build(BuildContext context) {
    final look = CardLook.of(card.design);
    return Semantics(
      button: onTap != null,
      label: '${card.title} ${card.masked}',
      child: AspectRatio(
        aspectRatio: 1.62,
        child: Material(
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          color: look.to,
          child: InkWell(
            onTap: onTap,
            child: Ink(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [look.from, look.to],
                ),
              ),
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned(
                      right: -box.maxWidth * .15,
                      top: -box.maxHeight * .12,
                      child: JohaMark(
                        size: box.maxHeight * 1.28,
                        color: look.mark,
                        engraved: look.mark == null,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            card.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.t.titleMedium?.copyWith(color: look.ink),
                          ),
                          if (balance) ...[
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                hideBalance ? '••••••' : money(card.balance, card.currency),
                                style: wide(21, color: look.ink),
                              ),
                            ),
                          ],
                          const Spacer(),
                          if (card.frozen)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Icon(Icons.ac_unit_rounded, size: 17, color: look.ink),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Muzlatilgan'.tr,
                                    style: context.t.labelMedium?.copyWith(color: look.ink),
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            '${card.masked}   ${card.expiry}',
                            style: context.t.bodyMedium?.copyWith(color: look.ink),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            card.network.label,
                            style: context.t.labelLarge?.copyWith(
                              color: look.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MiniCard extends StatelessWidget {
  const MiniCard(this.card, {super.key, this.width = 46});
  final BankCard card;
  final double width;
  @override
  Widget build(BuildContext context) {
    final look = CardLook.of(card.design);
    return Container(
      width: width,
      height: width * .66,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        gradient: LinearGradient(colors: [look.from, look.to]),
        border: Border.all(color: context.c.line),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 5),
      child: JohaMark(size: width * .42, color: look.mark?.withValues(alpha: .6)),
    );
  }
}

/// Qaysi kartadan yoki qaysi kartaga: bosilganda roʻyxat ochiladi.
class CardPicker extends StatelessWidget {
  const CardPicker({
    super.key,
    required this.label,
    required this.cards,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final List<BankCard> cards;
  final BankCard? value;
  final ValueChanged<BankCard> onChanged;

  @override
  Widget build(BuildContext context) {
    final hide = context.select<AppStore, bool>((s) => s.hideBalance);
    Widget row(BankCard c, {VoidCallback? onTap, Widget? trailing}) => Line(
      leading: MiniCard(c),
      title: hide ? '••••••' : money(c.balance, c.currency),
      subtitle: '${c.title} ${c.masked}${c.frozen ? ', ${'muzlatilgan'.tr}' : ''}',
      onTap: onTap,
      trailing: trailing,
    );
    final v = value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.t.labelMedium?.copyWith(color: context.c.ink2)),
          const SizedBox(height: 8),
          Group(
            children: [
              if (v == null)
                Line(
                  icon: Icons.credit_card_off_outlined,
                  title: 'Mos karta yoʻq'.tr,
                  subtitle: 'Asosiy sahifadan karta qoʻshing'.tr,
                )
              else
                row(
                  v,
                  trailing: cards.length > 1
                      ? Icon(Icons.expand_more_rounded, color: context.c.ink2)
                      : null,
                  onTap: cards.length < 2
                      ? null
                      : () async {
                          final picked = await sheet<BankCard>(
                            context,
                            label,
                            (ctx) => Group(
                              children: [
                                for (final c in cards)
                                  row(
                                    c,
                                    onTap: () => Navigator.pop(ctx, c),
                                    trailing: c.id == v.id
                                        ? Icon(Icons.check_rounded, color: ctx.c.goldInk)
                                        : null,
                                  ),
                              ],
                            ),
                          );
                          if (picked != null) onChanged(picked);
                        },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
