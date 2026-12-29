import 'dart:async';

import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/security.dart';
import '../../state/app_store.dart';
import 'kit.dart';

/// Kod nuqtalari va raqamli tugmalar. Tizim klaviaturasi ishlatilmaydi:
/// boshqa ilova klaviaturasi kodni koʻra olmasin.
class PinPad extends StatefulWidget {
  const PinPad({
    super.key,
    required this.onDone,
    this.message,
    this.error = false,
    this.enabled = true,
    this.onBio,
    this.keySize = 72,
  });

  /// `true` qaytsa kod toʻgʻri; `false` boʻlsa nuqtalar tozalanadi.
  final Future<bool> Function(String code) onDone;
  final String? message;
  final bool error;
  final bool enabled;
  final VoidCallback? onBio;
  final double keySize;

  @override
  State<PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<PinPad> with SingleTickerProviderStateMixin {
  String _code = '';
  bool _busy = false;
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _tap(String d) async {
    if (_busy || !widget.enabled || _code.length >= PinGuard.length) return;
    HapticFeedback.selectionClick();
    setState(() => _code += d);
    if (_code.length < PinGuard.length) return;
    _busy = true;
    final ok = await widget.onDone(_code);
    if (!mounted) return;
    if (!ok) {
      HapticFeedback.heavyImpact();
      if (!context.calm && widget.error) unawaited(_shake.forward(from: 0));
    }
    setState(() {
      _code = '';
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget key(Widget child, String label, VoidCallback? onTap) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox.square(
        dimension: widget.keySize,
        child: onTap == null
            ? null
            : Material(
                color: Colors.transparent,
                borderRadius: leaf(28),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: Center(child: child),
                ),
              ),
      ),
    );
    Widget digit(String d) =>
        key(Text(d, style: wide(25, color: widget.enabled ? c.ink : c.ink2)), d, () => _tap(d));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shake,
          builder: (_, child) {
            final t = _shake.value;
            final dx = t == 0 ? 0.0 : (1 - t) * 14 * ((t * 6).floor().isEven ? 1 : -1);
            return Transform.translate(offset: Offset(dx, 0), child: child);
          },
          child: Semantics(
            label: '{n} ta raqam kiritildi'.trp({'n': _code.length}),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < PinGuard.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    margin: const EdgeInsets.symmetric(horizontal: 9),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: i < _code.length ? c.gold : Colors.transparent,
                      border: Border.all(color: i < _code.length ? c.gold : c.ink2, width: 1.6),
                      borderRadius: leaf(9),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 42,
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: Text(
                widget.message ?? '',
                textAlign: TextAlign.center,
                style: context.t.bodyMedium?.copyWith(color: widget.error ? c.bad : c.ink2),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        for (final row in const ['123', '456', '789'])
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final d in row.split(''))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  child: digit(d),
                ),
            ],
          ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: key(
                Icon(Icons.fingerprint_rounded, size: 34, color: c.goldInk),
                'Barmoq izi yoki yuz'.tr,
                widget.onBio,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: digit('0'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              child: key(
                Icon(Icons.backspace_outlined, size: 25, color: c.ink2),
                'Oʻchirish'.tr,
                _code.isEmpty
                    ? null
                    : () => setState(() => _code = _code.substring(0, _code.length - 1)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Bloklanish vaqtini sanab, xabar matnini tayyorlaydi.
mixin PinMessages<T extends StatefulWidget> on State<T> {
  String? pinMessage;
  bool pinError = false;
  DateTime? _until;
  Timer? _tick;

  bool get pinBlocked => _until != null;

  void showBlocked(DateTime until) {
    _until = until;
    _tick?.cancel();
    void update() {
      final left = until.difference(DateTime.now()).inSeconds + 1;
      if (left <= 0) {
        _tick?.cancel();
        _until = null;
        pinError = false;
        pinMessage = null;
      } else {
        pinError = true;
        final m = left ~/ 60, s = left % 60;
        pinMessage = 'Juda koʻp xato. {t} dan keyin urinib koʻring'.trp({
          't': '$m:${s.toString().padLeft(2, '0')}',
        });
      }
    }

    update();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(update);
    });
  }

  bool applyPinResult(PinCheck r) {
    switch (r.outcome) {
      case PinOutcome.ok:
        pinError = false;
        pinMessage = null;
        return true;
      case PinOutcome.wrong:
        pinError = true;
        pinMessage = 'Kod notoʻgʻri. Yana {n} ta urinish bor'.trp({'n': r.left + 1});
      case PinOutcome.blocked:
        showBlocked(r.until!);
      case PinOutcome.wiped:
        break;
    }
    return false;
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }
}

/// Pul harakati yoki maxfiy maʼlumotdan oldin: avval biometriya, boʻlmasa kod.
Future<bool> authorize(BuildContext context, String reason) async {
  final store = context.read<AppStore>();
  if (store.bioOn && await store.confirmWithBio(reason) == BioResult.ok) return true;
  if (!context.mounted) return false;
  return await sheet<bool>(context, reason, (_) => const _PinSheet()) ?? false;
}

class _PinSheet extends StatefulWidget {
  const _PinSheet();
  @override
  State<_PinSheet> createState() => _PinSheetState();
}

class _PinSheetState extends State<_PinSheet> with PinMessages {
  @override
  void initState() {
    super.initState();
    pinMessage = 'Kirish kodini tering'.tr;
    context.read<AppStore>().pin.blockedUntil().then((u) {
      if (u != null && mounted) setState(() => showBlocked(u));
    });
  }

  @override
  Widget build(BuildContext context) => Center(
    child: PinPad(
      keySize: 64,
      message: pinMessage,
      error: pinError,
      enabled: !pinBlocked,
      onDone: (code) async {
        final r = await context.read<AppStore>().checkPin(code);
        if (!mounted) return false;
        setState(() => applyPinResult(r));
        if (r.outcome == PinOutcome.ok) Navigator.pop(this.context, true);
        return r.outcome == PinOutcome.ok;
      },
    ),
  );
}
