import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../widgets/kit.dart';
import '../widgets/txn.dart';
import 'analytics_page.dart';

enum _Flow { all, out, income }

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, this.cardId});
  final String? cardId;
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _search = TextEditingController();
  _Flow _flow = _Flow.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final q = _search.text.trim().toLowerCase();
    final list = store.data.txns.where((t) {
      if (widget.cardId != null && t.cardId != widget.cardId) return false;
      if (_flow == _Flow.out && t.income) return false;
      if (_flow == _Flow.income && !t.income) return false;
      if (q.isEmpty) return true;
      return t.title.tr.toLowerCase().contains(q) ||
          t.subtitle.tr.toLowerCase().contains(q) ||
          t.category.label.tr.toLowerCase().contains(q) ||
          t.note.toLowerCase().contains(q);
    }).toList();

    // Kunlar boʻyicha guruhlash; roʻyxat dangasa quriladi, minglab amalda ham qotmaydi.
    final days = <(DateTime, List<Txn>)>[];
    for (final t in list) {
      final d = DateTime(t.at.year, t.at.month, t.at.day);
      if (days.isEmpty || days.last.$1 != d) days.add((d, []));
      days.last.$2.add(t);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Tarix'.tr),
        titleSpacing: widget.cardId == null ? gutter : 4,
        automaticallyImplyLeading: widget.cardId != null,
        actions: [
          IconButton(
            tooltip: 'Xarajatlar tahlili'.tr,
            onPressed: () => push(context, const AnalyticsPage()),
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: store.refresh,
        color: context.c.goldInk,
        backgroundColor: context.c.raised,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 0),
              sliver: SliverList.list(
                children: [
                  Field(
                    label: 'Qidirish'.tr,
                    controller: _search,
                    hint: 'Nomi yoki turi'.tr,
                    onChanged: (_) => setState(() {}),
                    suffix: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Tozalash'.tr,
                            onPressed: () => setState(_search.clear),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                  ),
                  TagRow(
                    children: [
                      for (final (f, l) in [
                        (_Flow.all, 'Hammasi'.tr),
                        (_Flow.out, 'Chiqim'.tr),
                        (_Flow.income, 'Kirim'.tr),
                      ])
                        ChoiceTag(l, selected: _flow == f, onTap: () => setState(() => _flow = f)),
                    ],
                  ),
                ],
              ),
            ),
            if (days.isEmpty)
              SliverToBoxAdapter(
                child: Empty(
                  icon: Icons.search_off_rounded,
                  title: 'Hech narsa topilmadi'.tr,
                  body: 'Boshqa soʻz yozing yoki filtrni olib tashlang.'.tr,
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 32),
              sliver: SliverList.builder(
                itemCount: days.length,
                itemBuilder: (context, i) {
                  final (day, txns) = days[i];
                  final out = txns
                      .where((t) => t.spending)
                      .fold(0, (a, t) => a + store.toUzs(-t.amount, t.currency));
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 24, bottom: 10),
                        child: Row(
                          children: [
                            Expanded(child: Text(dayLabel(day), style: context.t.titleMedium)),
                            if (out > 0 && !store.hideBalance)
                              Text(money(-out, Currency.uzs), style: context.t.bodySmall),
                          ],
                        ),
                      ),
                      Group(children: [for (final t in txns) TxnLine(t, hide: store.hideBalance)]),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
