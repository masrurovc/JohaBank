import 'dart:async';

import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/money.dart';
import '../../core/security.dart';
import '../../core/validators.dart';
import '../../state/app_store.dart';
import '../widgets/brand_art.dart';
import '../widgets/kit.dart';
import '../widgets/pin.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ArcBackdrop(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(gutter + 4, 12, gutter + 4, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Align(alignment: Alignment.centerRight, child: LangSwitch()),
              const Spacer(flex: 3),
              const JohaMark(size: 116),
              const SizedBox(height: 28),
              const Wordmark(size: 40),
              const SizedBox(height: 22),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: Text(
                  'Hamma kartalaringiz, oʻtkazma va toʻlovlaringiz bitta ilovada.'.tr,
                  style: context.t.bodyLarge?.copyWith(fontSize: 18, height: 1.45),
                ),
              ),
              const Spacer(flex: 4),
              PrimaryButton(
                'Telefon raqami bilan kirish'.tr,
                onTap: () => push(context, const PhonePage()),
              ),
              if (Brand.demo) ...[
                const SizedBox(height: 14),
                Center(
                  child: Text('Sinov versiyasi. Pul haqiqiy emas.'.tr, style: context.t.bodySmall),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class LangSwitch extends StatelessWidget {
  const LangSwitch({super.key});
  @override
  Widget build(BuildContext context) {
    final now = langNotifier.value;
    final other = AppLang.values[(now.index + 1) % AppLang.values.length];
    return TextButton.icon(
      onPressed: () => context.read<AppStore>().setLang(other),
      icon: Icon(Icons.language_rounded, size: 19, color: context.c.ink2),
      label: Text(other.label, style: context.t.labelMedium),
    );
  }
}

class PhonePage extends StatefulWidget {
  const PhonePage({super.key});
  @override
  State<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends State<PhonePage> {
  final _phone = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final t = await context.read<AppStore>().api.requestOtp(_phone.text);
      if (mounted) unawaited(push(context, OtpPage(ticket: t, phone: _phone.text)));
    } catch (e) {
      _error = errorText(e);
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Screen(
    bottom: PrimaryButton(
      'Kod olish'.tr,
      busy: _busy,
      onTap: phoneValid(_phone.text) ? _send : null,
    ),
    children: [
      Text('Telefon raqamingiz'.tr, style: context.t.headlineSmall),
      const SizedBox(height: 10),
      Text(
        'SMS orqali tasdiqlash kodi keladi.'.tr,
        style: context.t.bodyMedium?.copyWith(color: context.c.ink2),
      ),
      const SizedBox(height: 28),
      Field(
        label: 'Telefon raqami'.tr,
        controller: _phone,
        prefix: '+998',
        hint: '90 123 45 67',
        big: true,
        autofocus: true,
        keyboard: TextInputType.phone,
        formatters: const [
          GroupFormatter([2, 3, 2, 2]),
        ],
        error: _error,
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => phoneValid(_phone.text) ? _send() : null,
      ),
    ],
  );
}

/// SMS kod kiritish: kirishda ham, karta ulashda ham shu ishlatiladi.
class CodeEntry extends StatefulWidget {
  const CodeEntry({super.key, required this.onCode, required this.onResend});

  /// Xato boʻlsa ApiException tashlaydi.
  final Future<void> Function(String code) onCode;
  final Future<void> Function() onResend;
  @override
  State<CodeEntry> createState() => _CodeEntryState();
}

class _CodeEntryState extends State<CodeEntry> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;
  int _left = 60;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _left = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) t.cancel();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit(String v) async {
    if (v.length < 4 || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onCode(v);
    } catch (e) {
      _error = errorText(e);
      _code.clear();
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Field(
        label: 'SMS kod'.tr,
        controller: _code,
        hint: '0000',
        big: true,
        autofocus: true,
        keyboard: TextInputType.number,
        formatters: const [
          GroupFormatter([4]),
        ],
        error: _error,
        onChanged: (v) {
          if (_error != null) setState(() => _error = null);
          _submit(v);
        },
        suffix: _busy
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.4),
                ),
              )
            : null,
      ),
      if (_left > 0)
        Text('Yangi kod {n} soniyadan keyin'.trp({'n': _left}), style: context.t.bodySmall)
      else
        TextButton(
          onPressed: () async {
            await widget.onResend();
            if (mounted) setState(_startTimer);
          },
          child: Text('Kodni qayta yuborish'.tr),
        ),
      if (Brand.demo) ...[
        const SizedBox(height: 22),
        Note('Sinov rejimida SMS yuborilmaydi. Kod: 1111'.tr),
      ],
    ],
  );
}

class OtpPage extends StatefulWidget {
  const OtpPage({super.key, required this.ticket, required this.phone});
  final String ticket;
  final String phone;
  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  late String _ticket = widget.ticket;

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    return Screen(
      children: [
        Text('Kodni kiriting'.tr, style: context.t.headlineSmall),
        const SizedBox(height: 10),
        Text('+998 ${widget.phone}', style: context.t.bodyMedium?.copyWith(color: context.c.ink2)),
        const SizedBox(height: 28),
        CodeEntry(
          onCode: (code) => store.signIn(_ticket, code),
          onResend: () async => _ticket = await store.api.requestOtp(widget.phone),
        ),
      ],
    );
  }
}

/// Yangi kod: ikki marta teriladi. Kirishdan keyin va sozlamadan ishlatiladi.
class NewPinPage extends StatefulWidget {
  const NewPinPage({super.key, required this.onDone, this.canGoBack = false});
  final Future<void> Function() onDone;
  final bool canGoBack;
  @override
  State<NewPinPage> createState() => _NewPinPageState();
}

class _NewPinPageState extends State<NewPinPage> {
  String? _first;
  String? _message;
  bool _error = false;

  Future<bool> _done(String code) async {
    if (_first == null) {
      if (pinWeak(code)) {
        setState(() {
          _error = true;
          _message = 'Bu kodni topish oson. Boshqasini tanlang'.tr;
        });
        return false;
      }
      setState(() {
        _first = code;
        _error = false;
        _message = null;
      });
      return true;
    }
    if (code != _first) {
      setState(() {
        _first = null;
        _error = true;
        _message = 'Kodlar mos kelmadi. Boshidan tering'.tr;
      });
      return false;
    }
    await context.read<AppStore>().createPin(code);
    await widget.onDone();
    return true;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(automaticallyImplyLeading: widget.canGoBack),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: gutter),
          child: Column(
            children: [
              Text(
                _first == null ? 'Kirish kodini oʻylab toping'.tr : 'Kodni takrorlang'.tr,
                style: context.t.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 36),
              PinPad(
                message: _message ?? 'Har kirishda va pul oʻtkazishda soʻraladi'.tr,
                error: _error,
                onDone: _done,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Birinchi sozlash: kod, keyin (telefon qoʻllasa) biometriya.
class SetupFlow extends StatefulWidget {
  const SetupFlow({super.key});
  @override
  State<SetupFlow> createState() => _SetupFlowState();
}

class _SetupFlowState extends State<SetupFlow> {
  bool _askBio = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    if (!_askBio) {
      return NewPinPage(
        onDone: () async {
          if (store.bioAvailable) {
            setState(() => _askBio = true);
          } else {
            store.finishSetup();
          }
        },
      );
    }
    return Scaffold(
      body: ArcBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                const LeafIcon(Icons.fingerprint_rounded, size: 88, filled: true),
                const SizedBox(height: 28),
                Text('Barmoq izi yoki yuz bilan kiring'.tr, style: context.t.headlineSmall),
                const SizedBox(height: 12),
                Text(
                  _error ??
                      'Telefoningizda sozlangan usul ishlatiladi. Izlar telefondan chiqmaydi, ilova ularni koʻrmaydi.'
                          .tr,
                  style: context.t.bodyLarge?.copyWith(
                    color: _error == null ? context.c.ink2 : context.c.bad,
                  ),
                ),
                const Spacer(flex: 2),
                PrimaryButton(
                  'Yoqish'.tr,
                  onTap: () async {
                    final r = await store.setBiometrics(true);
                    if (r == BioResult.ok) {
                      store.finishSetup();
                    } else if (mounted) {
                      setState(() => _error = bioMessage(r));
                    }
                  },
                ),
                const SizedBox(height: 10),
                QuietButton('Faqat kod bilan kirish'.tr, onTap: store.finishSetup),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String bioMessage(BioResult r) => switch (r) {
  BioResult.lockedOut => 'Biometriya vaqtincha bloklandi. Kod bilan kiring'.tr,
  BioResult.unavailable => 'Telefon sozlamalarida barmoq izi yoki yuzni qoʻshing'.tr,
  _ => 'Tasdiqlanmadi. Qayta urinib koʻring'.tr,
};
