import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/money.dart';
import '../../core/qr.dart';
import '../../state/app_store.dart';
import '../widgets/kit.dart';
import 'order_flow.dart';
import 'transfer_page.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final _cam = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _handled = false;
  String? _message;

  @override
  void dispose() {
    _cam.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture b) {
    if (_handled) return;
    final raw = b.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;
    final req = PayRequest.decode(raw);
    if (req == null) {
      setState(() => _message = 'Bu kod toʻlov uchun emas. Joha QR kodini skanerlang'.tr);
      return;
    }
    _handled = true;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => TransferPage(phone: req.phone, amount: req.amount),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JohaColors.night,
    extendBodyBehindAppBar: true,
    appBar: AppBar(
      systemOverlayStyle: overlayStyle(true),
      foregroundColor: JohaColors.ivory,
      title: Text('QR skaner'.tr, style: context.t.titleLarge?.copyWith(color: JohaColors.ivory)),
      actions: [
        IconButton(
          tooltip: 'Chiroq'.tr,
          onPressed: _cam.toggleTorch,
          icon: const Icon(Icons.flashlight_on_outlined),
        ),
      ],
    ),
    body: Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _cam,
          onDetect: _onDetect,
          errorBuilder: (context, e) => Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                e.errorCode == MobileScannerErrorCode.permissionDenied
                    ? 'Kameraga ruxsat yoʻq. Telefon sozlamalarida ruxsat bering'.tr
                    : 'Kamera ochilmadi. Qayta urinib koʻring'.tr,
                textAlign: TextAlign.center,
                style: context.t.bodyLarge?.copyWith(color: JohaColors.ivory),
              ),
            ),
          ),
        ),
        Center(
          child: Container(
            width: 250,
            height: 250,
            decoration: BoxDecoration(
              borderRadius: leaf(64),
              border: Border.all(color: JohaColors.dark.gold, width: 3),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(gutter),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _message ?? 'Kodni ramka ichiga tuting'.tr,
                    textAlign: TextAlign.center,
                    style: context.t.bodyLarge?.copyWith(color: JohaColors.ivory),
                  ),
                  const SizedBox(height: 16),
                  QuietButton(
                    'Mening QR kodim'.tr,
                    icon: Icons.qr_code_2_rounded,
                    onTap: () => Navigator.of(context)
                        .pushReplacement(MaterialPageRoute<void>(builder: (_) => const MyQrPage())),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class MyQrPage extends StatefulWidget {
  const MyQrPage({super.key});
  @override
  State<MyQrPage> createState() => _MyQrPageState();
}

class _MyQrPageState extends State<MyQrPage> {
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    final p = store.data.profile;
    final amount = parseMoney(_amount.text);
    final code = PayRequest(phone: p.phone, amount: amount).encode();
    final phone = '+998 ${GroupFormatter.apply(p.phone, const [2, 3, 2, 2])}';
    return Screen(
      title: 'Pul olish'.tr,
      bottom: PrimaryButton(
        'Havolani ulashish'.tr,
        onTap: () => store.guardSystemDialog(
          () => SharePlus.instance.share(
            ShareParams(
              text: amount > 0
                  ? 'Menga {s} yuboring: {p}\n{u}'.trp({
                      's': money(amount, Currency.uzs),
                      'p': phone,
                      'u': code,
                    })
                  : 'Menga pul yuboring: {p}\n{u}'.trp({'p': phone, 'u': code}),
            ),
          ),
        ),
      ),
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 8, bottom: 20),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: Colors.white, borderRadius: leaf(44)),
            child: QrImageView(
              data: code,
              size: 228,
              padding: EdgeInsets.zero,
              semanticsLabel: 'QR kod: {p}'.trp({'p': phone}),
              eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: JohaColors.night),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: JohaColors.night,
              ),
            ),
          ),
        ),
        Text(
          p.fullName.isEmpty ? phone : p.fullName,
          style: context.t.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          'Yuboruvchi kodni Joha ilovasida skanerlaydi'.tr,
          style: context.t.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 26),
        AmountField(
          controller: _amount,
          card: null,
          label: 'Summa (ixtiyoriy)'.tr,
          onChanged: () => setState(() {}),
        ),
      ],
    );
  }
}
