import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/photo_cleanup.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../widgets/kit.dart';

/// Uch bosqich: maʼlumot, hujjat rasmi, selfi.
class KycPage extends StatefulWidget {
  const KycPage({super.key});
  @override
  State<KycPage> createState() => _KycPageState();
}

class _KycPageState extends State<KycPage> {
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _birth = TextEditingController();
  final _passport = TextEditingController();
  final _pinfl = TextEditingController();
  int _step = 0;
  String? _doc;
  String? _selfie;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_first, _last, _birth, _passport, _pinfl]) {
      c.dispose();
    }
    // Rasmlar telefonda qolib ketmasin.
    unawaited(deletePhotos([?_doc, ?_selfie]));
    super.dispose();
  }

  DateTime? get _birthDate {
    final d = digitsOf(_birth.text);
    if (d.length != 8) return null;
    final day = int.parse(d.substring(0, 2));
    final month = int.parse(d.substring(2, 4));
    final year = int.parse(d.substring(4));
    final r = DateTime(year, month, day);
    // 31.02 kabi sanalar DateTime da surilib ketadi.
    if (r.day != day || r.month != month || year < 1900 || r.isAfter(DateTime.now())) return null;
    return r;
  }

  bool get _formOk =>
      _first.text.trim().length > 1 &&
      _last.text.trim().length > 1 &&
      _birthDate != null &&
      passportValid(_passport.text) &&
      pinflValid(_pinfl.text, birth: _birthDate);

  void _fillDemo() => setState(() {
    _first.text = 'Ali';
    _last.text = 'Valiyev';
    _birth.text = '15.03.1996';
    _passport.text = 'AA1234567';
    _pinfl.text = '31503961234567';
  });

  Future<void> _shoot({required bool selfie}) async {
    final path = await push<String>(context, _CameraPage(selfie: selfie));
    if (path == null || !mounted) return;
    setState(() => selfie ? _selfie = path : _doc = path);
    _advance();
  }

  void _advance() {
    if (_step < 2) {
      setState(() => _step++);
    } else {
      unawaited(_submit());
    }
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final nav = Navigator.of(context);
    try {
      await context.read<AppStore>().run(
        (a) => a.submitKyc(
          KycForm(
            firstName: _first.text,
            lastName: _last.text,
            birth: _birthDate!,
            passport: _passport.text,
            pinfl: _pinfl.text,
            documentPhoto: _doc,
            selfie: _selfie,
          ),
        ),
      );
      if (mounted) toast(context, 'Maʼlumotlar yuborildi'.tr);
      nav.popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == 0,
    onPopInvokedWithResult: (popped, _) {
      if (!popped && !_busy) setState(() => _step--);
    },
    child: Screen(
      title: 'Identifikatsiya'.tr,
      bottom: _step == 0
          ? PrimaryButton('Davom etish'.tr, onTap: _formOk ? _advance : null)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PrimaryButton(
                  'Rasmga olish'.tr,
                  busy: _busy,
                  onTap: () => _shoot(selfie: _step == 2),
                ),
                if (Brand.demo) ...[
                  const SizedBox(height: 10),
                  QuietButton('Rasmsiz davom etish (sinov)'.tr, onTap: _busy ? null : _advance),
                ],
              ],
            ),
      children: [
        Text(
          '{n}-bosqich, jami 3'.trp({'n': _step + 1}),
          style: context.t.labelMedium?.copyWith(color: context.c.ink2),
        ),
        const SizedBox(height: 10),
        Meter((_step + 1) / 3),
        const SizedBox(height: 26),
        ...switch (_step) {
          0 => _form(context),
          1 => _photo(
            context,
            Icons.badge_outlined,
            'Pasport yoki ID karta'.tr,
            'Rasmli tomonini yorugʻ joyda, yaltiramaydigan qilib oling. Hamma yozuv oʻqilsin.'.tr,
          ),
          _ => _photo(
            context,
            Icons.face_retouching_natural_outlined,
            'Oʻz suratingiz'.tr,
            'Yuzingizni oval ichiga joylang. Koʻzoynak va bosh kiyimni yeching.'.tr,
          ),
        },
        if (_error != null) ...[
          const SizedBox(height: 16),
          Note(_error!, icon: Icons.error_outline_rounded),
        ],
      ],
    ),
  );

  List<Widget> _photo(BuildContext context, IconData icon, String title, String body) => [
    Align(alignment: Alignment.centerLeft, child: LeafIcon(icon, size: 96)),
    const SizedBox(height: 24),
    Text(title, style: context.t.headlineSmall),
    const SizedBox(height: 10),
    Text(body, style: context.t.bodyLarge?.copyWith(color: context.c.ink2)),
  ];

  List<Widget> _form(BuildContext context) {
    final pin = digitsOf(_pinfl.text);
    final birth = digitsOf(_birth.text);
    void refresh(String _) => setState(() {});
    return [
      Text('Pasportdagi maʼlumotlar'.tr, style: context.t.headlineSmall),
      const SizedBox(height: 22),
      Field(
        label: 'Ism'.tr,
        controller: _first,
        caps: TextCapitalization.words,
        action: TextInputAction.next,
        onChanged: refresh,
      ),
      Field(
        label: 'Familiya'.tr,
        controller: _last,
        caps: TextCapitalization.words,
        action: TextInputAction.next,
        onChanged: refresh,
      ),
      Field(
        label: 'Tugʻilgan sana'.tr,
        controller: _birth,
        hint: 'KK.OO.YYYY'.tr,
        keyboard: TextInputType.number,
        formatters: const [_DateFormatter()],
        error: birth.length == 8 && _birthDate == null ? 'Bunday sana yoʻq'.tr : null,
        onChanged: refresh,
      ),
      Field(
        label: 'Pasport seriyasi va raqami'.tr,
        controller: _passport,
        hint: 'AA1234567',
        caps: TextCapitalization.characters,
        maxLength: 9,
        formatters: [
          FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
          TextInputFormatter.withFunction((_, n) => n.copyWith(text: n.text.toUpperCase())),
        ],
        error: _passport.text.length == 9 && !passportValid(_passport.text)
            ? 'Pasport seriyasi va raqamini tekshiring'.tr
            : null,
        onChanged: refresh,
      ),
      Field(
        label: 'JSHSHIR'.tr,
        controller: _pinfl,
        hint: '14 raqam'.tr,
        keyboard: TextInputType.number,
        maxLength: 14,
        formatters: [FilteringTextInputFormatter.digitsOnly],
        error: pin.length == 14 && _birthDate != null && !pinflValid(pin, birth: _birthDate)
            ? 'JSHSHIR tugʻilgan sanaga mos emas'.tr
            : null,
        onChanged: refresh,
      ),
      if (Brand.demo) ...[
        Note('Sinov versiyasi: haqiqiy pasport maʼlumotini kiritmang.'.tr),
        const SizedBox(height: 10),
        QuietButton('Sinov maʼlumotini toʻldirish'.tr, onTap: _fillDemo),
      ],
    ];
  }
}

class _DateFormatter extends TextInputFormatter {
  const _DateFormatter();
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) {
    var d = next.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 8) d = d.substring(0, 8);
    final b = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i == 2 || i == 4) b.write('.');
      b.write(d[i]);
    }
    final t = b.toString();
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class _CameraPage extends StatefulWidget {
  const _CameraPage({required this.selfie});
  final bool selfie;
  @override
  State<_CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<_CameraPage> {
  CameraController? _cam;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    final store = context.read<AppStore>();
    try {
      final all = await availableCameras();
      if (all.isEmpty) throw CameraException('none', 'no camera');
      final want = widget.selfie ? CameraLensDirection.front : CameraLensDirection.back;
      final cam = CameraController(
        all.firstWhere((c) => c.lensDirection == want, orElse: () => all.first),
        ResolutionPreset.high,
        enableAudio: false,
      );
      // Ruxsat oynasi ilovani fonga oʻtkazishi mumkin.
      await store.guardSystemDialog(cam.initialize);
      if (!mounted) {
        await cam.dispose();
        return;
      }
      setState(() => _cam = cam);
    } on CameraException catch (e) {
      if (!mounted) return;
      setState(
        () => _error = e.code.startsWith('CameraAccess')
            ? 'Kameraga ruxsat yoʻq. Telefon sozlamalarida ruxsat bering'.tr
            : 'Kamera ochilmadi. Qayta urinib koʻring'.tr,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_cam?.dispose());
    super.dispose();
  }

  Future<void> _shot() async {
    final cam = _cam;
    if (cam == null || _busy) return;
    setState(() => _busy = true);
    try {
      final f = await cam.takePicture();
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.of(context).pop(kIsWeb ? 'web' : f.path);
    } on CameraException {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Rasm olinmadi. Qayta urinib koʻring'.tr;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cam = _cam;
    return Scaffold(
      backgroundColor: JohaColors.night,
      appBar: AppBar(systemOverlayStyle: overlayStyle(true), foregroundColor: JohaColors.ivory),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: gutter),
                child: _error != null
                    ? Center(
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: context.t.bodyLarge?.copyWith(color: JohaColors.ivory),
                        ),
                      )
                    : cam == null
                    ? const Center(child: CircularProgressIndicator())
                    : Center(
                        child: AspectRatio(
                          aspectRatio: widget.selfie ? .78 : 1.45,
                          child: Container(
                            foregroundDecoration: ShapeDecoration(
                              shape: widget.selfie
                                  ? OvalBorder(
                                      side: BorderSide(color: JohaColors.dark.gold, width: 3),
                                    )
                                  : RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(color: JohaColors.dark.gold, width: 3),
                                    ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            decoration: ShapeDecoration(
                              shape: widget.selfie
                                  ? const OvalBorder()
                                  : RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                            ),
                            child: FittedBox(
                              fit: BoxFit.cover,
                              child: SizedBox(
                                width: cam.value.previewSize?.height ?? 480,
                                height: cam.value.previewSize?.width ?? 640,
                                child: CameraPreview(cam),
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(gutter),
              child: PrimaryButton(
                'Rasmga olish'.tr,
                busy: _busy,
                onTap: cam == null || _error != null ? null : _shot,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
