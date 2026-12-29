import 'package:provider/provider.dart';

import '../../state/app_store.dart';
import '../history/history_page.dart';
import '../payments/payments_page.dart';
import '../profile/more_page.dart';
import '../transfer/qr_pages.dart';
import '../widgets/kit.dart';
import 'home_page.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  final _opened = {0};

  void _go(int i) => setState(() {
    _tab = i;
    _opened.add(i);
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    context.select<AppStore, ThemeMode>((s) => s.themeMode);
    final pages = [
      HomePage(onSeeHistory: () => _go(2), onSeePayments: () => _go(1)),
      const PaymentsPage(),
      const HistoryPage(),
      const MorePage(),
    ];
    Widget item(int i, IconData icon, IconData on, String label) {
      final sel = _tab == i;
      return Expanded(
        child: Semantics(
          selected: sel,
          button: true,
          child: InkResponse(
            onTap: () => _go(i),
            radius: 40,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(sel ? on : icon, size: 24, color: sel ? c.goldInk : c.ink2),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.t.labelSmall?.copyWith(
                    color: sel ? c.ink : c.ink2,
                    fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            for (var i = 0; i < pages.length; i++)
              _opened.contains(i) ? pages[i] : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: Material(
          color: c.surface,
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 68,
              child: Row(
                children: [
                  item(0, Icons.home_outlined, Icons.home_rounded, 'Asosiy'.tr),
                  item(1, Icons.grid_view_outlined, Icons.grid_view_rounded, 'Toʻlovlar'.tr),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Semantics(
                      button: true,
                      label: 'QR skaner'.tr,
                      excludeSemantics: true,
                      child: Material(
                        color: c.gold,
                        borderRadius: leaf(22),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => push(context, const ScanPage()),
                          child: const SizedBox.square(
                            dimension: 54,
                            child: Icon(
                              Icons.qr_code_scanner_rounded,
                              color: JohaColors.night,
                              size: 27,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  item(2, Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Tarix'.tr),
                  item(3, Icons.person_outline_rounded, Icons.person_rounded, 'Profil'.tr),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
