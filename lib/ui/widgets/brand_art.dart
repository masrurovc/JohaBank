import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/brand.dart';
import '../../core/theme.dart';

/// Logo belgisi, 82×100 birlikli toʻrda. Asl rasmdan vektorga oʻtkazilgan.
Path markPath() {
  final p = Path()
    // tashqi J
    ..moveTo(81.8, 21.7)
    ..lineTo(61.98, 29.3)
    ..lineTo(61.98, 46)
    ..cubicTo(61.98, 64, 62, 72.4, 56.54, 79.4)
    ..cubicTo(51, 86.5, 44, 88.8, 31, 90.8)
    ..lineTo(0, 96.2)
    ..lineTo(27, 99.3)
    ..cubicTo(34, 100.1, 41, 100.1, 45.5, 99.5)
    ..cubicTo(53, 98.4, 59.6, 96, 64.8, 92.7)
    ..cubicTo(72.2, 88.4, 78.2, 80.2, 80.5, 71.5)
    ..cubicTo(81.8, 66.5, 81.8, 62, 81.8, 42)
    ..close()
    // chap chorak
    ..moveTo(0, 59.1)
    ..lineTo(24.9, 59.1)
    ..cubicTo(25.1, 63, 25, 65, 24.7, 66.8)
    ..cubicTo(23.9, 72.6, 21.5, 77.4, 17.3, 81.5)
    ..cubicTo(13.5, 85.4, 7, 89.6, 0, 93.7)
    ..close()
    // ichki J
    ..moveTo(55, 32)
    ..lineTo(35.4, 39.4)
    ..lineTo(35.4, 52)
    ..cubicTo(35.4, 62, 35.4, 64.7, 35, 66.8)
    ..cubicTo(34.1, 72, 32.6, 75.1, 29.5, 78.3)
    ..cubicTo(26.5, 81.3, 21, 84.5, 15.9, 87.6)
    ..lineTo(27, 85.9)
    ..cubicTo(37, 84.4, 41.2, 83.1, 45.8, 80)
    ..cubicTo(50.1, 77, 53.2, 72.6, 54.3, 67.8)
    ..cubicTo(55, 64.8, 55, 62, 55, 48)
    ..close()
    // ustki boʻlak
    ..moveTo(65.3, 0)
    ..lineTo(65.3, 18.8)
    ..lineTo(25.2, 36.1)
    ..lineTo(25.2, 29)
    ..cubicTo(25.2, 23, 27, 19, 32.3, 15.7)
    ..cubicTo(35, 14, 39, 11.8, 42.4, 10.3)
    ..close();
  return p;
}

class JohaMark extends StatelessWidget {
  const JohaMark({super.key, this.size = 48, this.color, this.engraved = false});
  final double size;

  /// Faqat oltin kontur: karta ustida yozuvga xalaqit bermaydi.
  final bool engraved;

  /// Berilmasa metall oltin.
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size * .82, size), painter: _MarkPainter(color, engraved));
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color, this.engraved);
  final Color? color;
  final bool engraved;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    if (color != null) {
      paint.color = color!;
    } else {
      paint.shader = const LinearGradient(
        begin: Alignment(-.6, -1),
        end: Alignment(.7, 1),
        colors: JohaColors.goldRamp,
      ).createShader(const Rect.fromLTWH(0, 0, 82, 100));
    }
    canvas.scale(size.height / 100);
    if (engraved) {
      canvas.drawPath(markPath(), Paint()..color = const Color(0x0FFFFFFF));
      paint
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 140 / size.height;
    }
    canvas.drawPath(markPath(), paint);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color || old.engraved != engraved;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 26, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: Brand.name,
    excludeSemantics: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Brand.word,
          style: wide(size, weight: FontWeight.w600, color: color ?? context.c.ink),
        ),
        Transform.translate(
          // Harflar orasidagi masofaning yarmi chapda qoladi, uni qaytaramiz.
          offset: Offset(size * -.09, 0),
          child: Text(
            Brand.wordTail,
            style: TextStyle(
              fontFamily: 'Onest',
              fontWeight: FontWeight.w600,
              fontSize: size * .44,
              letterSpacing: size * .3,
              height: 1.2,
              color: context.c.goldInk,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Ilovaning asosiy belgisi: logodagi tungi ellips va uning chetidagi bitta oltin yoy.
class ArcBackdrop extends StatelessWidget {
  const ArcBackdrop({super.key, required this.child, this.turn = -.42, this.drop = .1});
  final Widget child;
  final double turn;

  /// Ellips markazi balandlikning qaysi qismida (0 = oʻrta, manfiy = tepa).
  final double drop;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(child: CustomPaint(painter: _ArcPainter(context.c, turn, drop))),
      child,
    ],
  );
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter(this.c, this.turn, this.drop);
  final JohaColors c;
  final double turn;
  final double drop;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    canvas.drawRect(
      full,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.dusk, Color.lerp(c.dusk, c.bg, .7)!, c.dusk],
        ).createShader(full),
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height * (.5 + drop));
    canvas.rotate(turn);
    final d = math.sqrt(size.width * size.width + size.height * size.height);
    final oval = Rect.fromCenter(center: Offset.zero, width: size.width * 1.02, height: d * 1.05);
    canvas.drawOval(oval, Paint()..color = c.bg);
    canvas.drawOval(
      oval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = SweepGradient(
          colors: [
            c.gold.withValues(alpha: .5),
            c.gold.withValues(alpha: 0),
            c.gold.withValues(alpha: 0),
            c.gold.withValues(alpha: .8),
            c.gold.withValues(alpha: 0),
            c.gold.withValues(alpha: 0),
            c.gold,
            c.gold.withValues(alpha: .5),
          ],
          stops: const [0, .06, .3, .4, .5, .74, .91, 1],
        ).createShader(oval),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArcPainter o) => o.c != c || o.turn != turn || o.drop != drop;
}

/// Qulf ochilganda yoy kengayib, ortidagi ekranni ochadi.
class ArcReveal extends StatelessWidget {
  const ArcReveal({super.key, required this.t, required this.child});

  /// 0: butunlay yopiq, 1: butunlay ochiq.
  final Animation<double> t;

  /// Ustki qatlam (qulf ekrani). U yoydan tashqarida qoladi.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final gold = context.c.gold;
    return AnimatedBuilder(
      animation: t,
      child: child,
      builder: (context, child) => t.value == 0
          ? child!
          : CustomPaint(
              foregroundPainter: _RimPainter(t.value, gold),
              child: ClipPath(clipper: _HoleClipper(t.value), child: child),
            ),
    );
  }
}

Rect _hole(Size s, double t) {
  final e = Curves.easeInOutCubic.transform(t);
  final h = s.height * 2.9 * e;
  return Rect.fromCenter(
    center: Offset(s.width / 2, s.height * 1.05),
    width: math.max(s.width * 2.6 * e, 1),
    height: math.max(h, 1),
  );
}

class _HoleClipper extends CustomClipper<Path> {
  const _HoleClipper(this.t);
  final double t;
  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addOval(_hole(size, t));
  @override
  bool shouldReclip(_HoleClipper o) => o.t != t;
}

class _RimPainter extends CustomPainter {
  const _RimPainter(this.t, this.gold);
  final double t;
  final Color gold;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawOval(
      _hole(size, t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = gold.withValues(alpha: 1 - t * t),
    );
  }

  @override
  bool shouldRepaint(_RimPainter o) => o.t != t;
}
