import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/brand.dart';
import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../transfer/order_flow.dart';
import '../widgets/kit.dart';
import '../widgets/txn.dart';

/// Amal natijasi. `fresh`: hozirgina bajarildi, tarixdan ochilgani emas.
class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key, required this.txn, this.fresh = false});
  final Txn txn;
  final bool fresh;
  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  bool _saved = false;

  List<(String, String)> _rows(AppStore store) {
    final t = widget.txn;
    final card = store.cardById(t.cardId);
    return [
      ('Sana'.tr, '${dayLabel(t.at)}, ${timeLabel(t.at)}'),
      if (card != null) ('Karta'.tr, '${card.title} ${card.masked}'),
      if (t.subtitle.isNotEmpty) ('Maʼlumot'.tr, t.subtitle.tr),
      if (t.details['account'] != null) ('Hisob'.tr, t.details['account']!),
      if (t.details['receive'] != null) ('Tushgan summa'.tr, t.details['receive']!),
      if (t.fee > 0) ('Komissiya'.tr, money(t.fee, t.currency)),
      if (t.note.isNotEmpty) ('Izoh'.tr, t.note),
      if (t.details['ref'] != null) ('Chek raqami'.tr, t.details['ref']!),
    ];
  }

  Future<void> _share(AppStore store) => store.guardSystemDialog(
    () => SharePlus.instance.share(
      ShareParams(
        text: [
          Brand.name + (Brand.demo ? ' (${'sinov'.tr})' : ''),
          widget.txn.title.tr,
          money(widget.txn.amount, widget.txn.currency),
          for (final (k, v) in _rows(store)) '$k: $v',
        ].join('\n'),
      ),
    ),
  );

  Future<void> _saveTemplate(AppStore store) async {
    final name = TextEditingController(text: widget.txn.title.tr);
    final ok = await sheet<bool>(
      context,
      'Andoza sifatida saqlash'.tr,
      (ctx) => Column(
        children: [
          Field(label: 'Nomi'.tr, controller: name, autofocus: true, maxLength: 30),
          PrimaryButton('Saqlash'.tr, onTap: () => Navigator.pop(ctx, true)),
        ],
      ),
    );
    final title = name.text.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) => name.dispose());
    if (ok != true || title.isEmpty) return;
    await store.run((a) => a.saveTemplate(title, widget.txn.repeat!));
    if (mounted) {
      setState(() => _saved = true);
      toast(context, 'Andoza saqlandi'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    final t = widget.txn;
    final c = context.c;
    return Screen(
      bottom: widget.fresh
          ? PrimaryButton('Tayyor'.tr, onTap: () => Navigator.of(context).pop())
          : null,
      children: [
        if (widget.fresh)
          const Align(alignment: Alignment.centerLeft, child: _Tick())
        else
          Align(
            alignment: Alignment.centerLeft,
            child: LeafIcon(categoryIcon(t.category), size: 64),
          ),
        const SizedBox(height: 22),
        Text(widget.fresh ? 'Bajarildi'.tr : t.title.tr, style: context.t.headlineSmall),
        if (widget.fresh) ...[
          const SizedBox(height: 6),
          Text(t.title.tr, style: context.t.bodyLarge?.copyWith(color: c.ink2)),
        ],
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            money(t.amount, t.currency, sign: true),
            style: context.t.displaySmall?.copyWith(color: t.income ? c.good : c.ink),
          ),
        ),
        const SizedBox(height: 26),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(20)),
          child: Column(children: [for (final (k, v) in _rows(store)) Pair(k, v)]),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: QuietButton(
                'Ulashish'.tr,
                icon: Icons.ios_share_rounded,
                onTap: () => _share(store),
              ),
            ),
            if (t.repeat != null) ...[
              const SizedBox(width: 10),
              Expanded(
                child: QuietButton(
                  'Takrorlash'.tr,
                  icon: Icons.replay_rounded,
                  onTap: () => repeatOrder(context, t.repeat!),
                ),
              ),
            ],
          ],
        ),
        if (t.repeat != null && t.repeat!.kind != OrderKind.goalIn && !_saved) ...[
          const SizedBox(height: 10),
          QuietButton(
            'Andoza sifatida saqlash'.tr,
            icon: Icons.bookmark_add_outlined,
            onTap: () => _saveTemplate(store),
          ),
        ],
      ],
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick();
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: context.calm ? 1 : .4, end: 1),
    duration: const Duration(milliseconds: 420),
    curve: Curves.easeOutBack,
    builder: (_, v, child) =>
        Transform.scale(scale: v, alignment: Alignment.centerLeft, child: child),
    child: const LeafIcon(Icons.check_rounded, size: 80, filled: true),
  );
}
