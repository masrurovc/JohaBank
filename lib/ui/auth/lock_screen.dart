import 'package:provider/provider.dart';

import '../../core/security.dart';
import '../../state/app_store.dart';
import '../widgets/brand_art.dart';
import '../widgets/kit.dart';
import '../widgets/pin.dart';
import 'auth_flow.dart';

/// Navigator ustida turadi, shuning uchun bu yerda dialog va tooltip ochilmaydi.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with PinMessages {
  bool _forgot = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    store.pin.blockedUntil().then((u) {
      if (u != null && mounted) setState(() => showBlocked(u));
    });
    if (store.bioOn) WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
  }

  Future<void> _bio() async {
    final store = context.read<AppStore>();
    if (store.systemDialog || !store.locked) return;
    final r = await store.unlockWithBio();
    if (!mounted || r == BioResult.ok || r == BioResult.cancelled) return;
    setState(() {
      pinError = false;
      pinMessage = bioMessage(r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final name = store.hasData ? store.data.profile.firstName : '';
    return Material(
      color: context.c.bg,
      child: ArcBackdrop(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: gutter, vertical: 16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Column(
                        children: [
                          const JohaMark(size: 64),
                          const SizedBox(height: 20),
                          Text(
                            name.isEmpty
                                ? 'Kirish kodini tering'.tr
                                : 'Salom, {name}'.trp({'name': name}),
                            style: context.t.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                      if (_forgot)
                        Column(
                          children: [
                            Text(
                              'Ilova tozalanadi. Telefon raqamingizga kelgan SMS bilan qayta kirasiz va yangi kod qoʻyasiz.'
                                  .tr,
                              textAlign: TextAlign.center,
                              style: context.t.bodyLarge,
                            ),
                            const SizedBox(height: 24),
                            QuietButton(
                              'Chiqish va qayta kirish'.tr,
                              danger: true,
                              onTap: store.signOut,
                            ),
                            const SizedBox(height: 10),
                            QuietButton('Orqaga'.tr, onTap: () => setState(() => _forgot = false)),
                          ],
                        )
                      else ...[
                        PinPad(
                          message: pinMessage,
                          error: pinError,
                          enabled: !pinBlocked,
                          onBio: store.bioOn ? _bio : null,
                          onDone: (code) async {
                            final r = await store.unlockWithPin(code);
                            if (!mounted) return false;
                            setState(() => applyPinResult(r));
                            return r.outcome == PinOutcome.ok;
                          },
                        ),
                        TextButton(
                          onPressed: () => setState(() => _forgot = true),
                          child: Text(
                            'Kodni unutdim'.tr,
                            style: context.t.labelMedium?.copyWith(color: context.c.ink2),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
