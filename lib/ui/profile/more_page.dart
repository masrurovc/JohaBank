import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/money.dart';
import '../../core/security.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../auth/auth_flow.dart';
import '../widgets/kit.dart';
import '../widgets/pin.dart';
import 'kyc_page.dart';
import 'support_page.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  static String _lockLabel(int s) => switch (s) {
    0 => 'Darhol'.tr,
    60 => '1 daqiqadan keyin'.tr,
    _ => '5 daqiqadan keyin'.tr,
  };

  static String _themeLabel(ThemeMode m) => switch (m) {
    ThemeMode.dark => 'Tungi'.tr,
    ThemeMode.light => 'Kunduzgi'.tr,
    ThemeMode.system => 'Telefon sozlamasi boʻyicha'.tr,
  };

  Future<void> _pick<T>(
    BuildContext context,
    String title,
    List<T> values,
    T current,
    String Function(T) label,
    void Function(T) onPick,
  ) async {
    final v = await sheet<T>(
      context,
      title,
      (ctx) => Group(
        inset: 20,
        children: [
          for (final x in values)
            Line(
              title: label(x),
              trailing: x == current ? Icon(Icons.check_rounded, color: ctx.c.goldInk) : null,
              onTap: () => Navigator.pop(ctx, x),
            ),
        ],
      ),
    );
    if (v != null) onPick(v);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final p = store.data.profile;
    final limits = store.data.limits;
    final verified = p.kyc == KycStatus.verified;
    final phone = '+998 ${GroupFormatter.apply(p.phone, const [2, 3, 2, 2])}';

    return Scaffold(
      appBar: AppBar(
        title: Text('Profil'.tr),
        titleSpacing: gutter,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 32),
        children: [
          Text(p.fullName.isEmpty ? phone : p.fullName, style: context.t.headlineSmall),
          if (p.fullName.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(phone, style: context.t.bodySmall),
            ),
          const SizedBox(height: 18),
          Group(
            children: [
              Line(
                icon: verified ? Icons.verified_user_rounded : Icons.verified_user_outlined,
                title: switch (p.kyc) {
                  KycStatus.none => 'Identifikatsiyadan oʻting'.tr,
                  KycStatus.pending => 'Maʼlumotlaringiz tekshirilmoqda'.tr,
                  KycStatus.verified => 'Shaxsingiz tasdiqlangan'.tr,
                },
                subtitle: verified ? 'Pasport {p}'.trp({'p': p.passport}) : null,
                chevron: p.kyc == KycStatus.none,
                onTap: p.kyc == KycStatus.none ? () => push(context, const KycPage()) : null,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Oylik limit'.tr, style: context.t.labelSmall),
                    const SizedBox(height: 10),
                    Meter(store.data.usedThisMonth / limits.perMonth),
                    const SizedBox(height: 10),
                    Text(
                      '{a} / {b}'.trp({
                        'a': money(store.data.usedThisMonth, Currency.uzs, unit: false),
                        'b': money(limits.perMonth, Currency.uzs),
                      }),
                      style: context.t.bodyMedium,
                    ),
                    Text(
                      'Bir amalda {s} gacha'.trp({'s': money(limits.perOperation, Currency.uzs)}),
                      style: context.t.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Heading('Xavfsizlik'.tr),
          Group(
            children: [
              Line(
                icon: Icons.fingerprint_rounded,
                title: 'Barmoq izi yoki yuz'.tr,
                subtitle: store.bioAvailable
                    ? 'Kirish va toʻlovni tasdiqlash uchun'.tr
                    : 'Telefon sozlamalarida barmoq izi yoki yuzni qoʻshing'.tr,
                trailing: Switch(
                  value: store.bioOn,
                  onChanged: !store.bioAvailable
                      ? null
                      : (v) async {
                          final r = await store.setBiometrics(v);
                          if (r != BioResult.ok && context.mounted) toast(context, bioMessage(r));
                        },
                ),
              ),
              Line(
                icon: Icons.dialpad_rounded,
                title: 'Kirish kodini almashtirish'.tr,
                chevron: true,
                onTap: () async {
                  if (!await authorize(context, 'Avvalgi kodni tasdiqlang'.tr)) return;
                  if (!context.mounted) return;
                  await push(
                    context,
                    Builder(
                      builder: (ctx) => NewPinPage(
                        canGoBack: true,
                        onDone: () async {
                          Navigator.of(ctx).pop();
                          toast(context, 'Kod almashtirildi'.tr);
                        },
                      ),
                    ),
                  );
                },
              ),
              Line(
                icon: Icons.lock_clock_outlined,
                title: 'Avtomatik qulflash'.tr,
                subtitle: _lockLabel(store.lockAfter),
                chevron: true,
                onTap: () => _pick(
                  context,
                  'Avtomatik qulflash'.tr,
                  const [0, 60, 300],
                  store.lockAfter,
                  _lockLabel,
                  store.setLockAfter,
                ),
              ),
              Line(icon: Icons.lock_outline_rounded, title: 'Hozir qulflash'.tr, onTap: store.lock),
            ],
          ),
          Heading('Ilova'.tr),
          Group(
            children: [
              Line(
                icon: Icons.language_rounded,
                title: 'Til'.tr,
                subtitle: langNotifier.value.label,
                chevron: true,
                onTap: () => _pick(
                  context,
                  'Til'.tr,
                  AppLang.values,
                  langNotifier.value,
                  (l) => l.label,
                  store.setLang,
                ),
              ),
              Line(
                icon: Icons.contrast_rounded,
                title: 'Koʻrinish'.tr,
                subtitle: _themeLabel(store.themeMode),
                chevron: true,
                onTap: () => _pick(
                  context,
                  'Koʻrinish'.tr,
                  const [ThemeMode.dark, ThemeMode.light, ThemeMode.system],
                  store.themeMode,
                  _themeLabel,
                  store.setTheme,
                ),
              ),
              Line(
                icon: Icons.help_outline_rounded,
                title: 'Yordam'.tr,
                chevron: true,
                onTap: () => push(context, const SupportPage()),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Group(
            children: [
              Line(
                icon: Icons.logout_rounded,
                title: 'Chiqish'.tr,
                danger: true,
                onTap: () async {
                  final yes = await confirm(
                    context,
                    title: 'Ilovadan chiqasizmi?'.tr,
                    body: Brand.demo
                        ? 'Sinov maʼlumotlari oʻchadi. Qayta kirsangiz yangidan boshlanadi.'.tr
                        : 'Qayta kirish uchun SMS kod kerak boʻladi.'.tr,
                    action: 'Chiqish'.tr,
                  );
                  if (yes) await store.signOut();
                },
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            '${Brand.name} 0.1.0${Brand.demo ? ', ${'sinov versiyasi'.tr}' : ''}',
            textAlign: TextAlign.center,
            style: context.t.labelSmall,
          ),
        ],
      ),
    );
  }
}
