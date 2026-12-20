import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

// Vector artwork drawn in code: logo, flags and scene illustrations. No
// photographs or third-party images are bundled.

Path starPath(Offset c, double r, {double inner = 0.38, double rotation = -math.pi / 2}) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final rad = i.isEven ? r : r * inner;
    final a = rotation + i * math.pi / 5;
    final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  return p..close();
}

/// The FluentMe app icon (globe, flags, microphone and book).
class AppIcon extends StatelessWidget {
  const AppIcon({super.key, this.size = 96, this.shadow = true});
  final double size;
  final bool shadow;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.21),
          boxShadow: shadow ? [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: size * 0.18, offset: Offset(0, size * 0.06))] : null,
        ),
        child: Image.asset('assets/brand/app_icon.png', width: size, height: size, filterQuality: FilterQuality.medium),
      );
}

/// FluentMe mark: an open book with fanned pages and a star.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 56, this.withBackground = true});
  final double size;
  final bool withBackground;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LogoPainter(withBackground));
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.bg);
  final bool bg;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    if (bg) {
      final r = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(w * 0.24));
      canvas.drawRRect(
          r,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1B4FA8), AppColors.navy],
            ).createShader(Offset.zero & s));
    }
    const golds = [AppColors.amber, Color(0xFFE08A00), Color(0xFFC87600)];
    const whites = [1.0, 0.72, 0.5];
    final gold = Paint()..color = AppColors.amber;
    Path page(double sgn, int i) {
      final tipX = 0.5 + sgn * (0.30 + i * 0.05), tipY = 0.48 - i * 0.08;
      return Path()
        ..moveTo(w * 0.5, w * 0.80)
        ..cubicTo(w * (0.5 + sgn * 0.18), w * 0.80, w * (0.5 + sgn * 0.34), w * 0.70, w * tipX, w * tipY)
        ..cubicTo(w * (0.5 + sgn * 0.22), w * (0.46 - i * 0.07), w * (0.5 + sgn * 0.08), w * (0.52 - i * 0.06), w * 0.5, w * (0.60 - i * 0.05))
        ..close();
    }

    for (final i in const [2, 1, 0]) {
      canvas.drawPath(page(-1, i), Paint()..color = Colors.white.withValues(alpha: whites[i]));
      canvas.drawPath(page(1, i), Paint()..color = golds[i]);
    }
    canvas.drawPath(starPath(Offset(w * 0.5, w * 0.25), w * 0.10, inner: 0.42), gold);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter old) => old.bg != bg;
}

/// "FluentMe" wordmark: Fluent in navy (or white), Me in amber.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 26, this.light = false});
  final double size;
  final bool light;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: 'Fluent', style: TextStyle(color: light || dark ? Colors.white : AppColors.navy)),
        const TextSpan(text: 'Me', style: TextStyle(color: AppColors.amber)),
      ]),
      style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, letterSpacing: -0.5),
    );
  }
}

enum FlagKind { uk, china }

class FlagBadge extends StatelessWidget {
  const FlagBadge(this.kind, {super.key, this.size = 44});
  final FlagKind kind;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 6)],
        ),
        child: ClipOval(child: CustomPaint(painter: _FlagPainter(kind))),
      );
}

class _FlagPainter extends CustomPainter {
  _FlagPainter(this.kind);
  final FlagKind kind;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    if (kind == FlagKind.china) {
      canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFDE2910));
      final y = Paint()..color = const Color(0xFFFFDE00);
      canvas.drawPath(starPath(Offset(w * 0.3, h * 0.36), w * 0.17), y);
      for (final (dx, dy) in [(0.52, 0.18), (0.62, 0.3), (0.62, 0.46), (0.52, 0.58)]) {
        canvas.drawPath(starPath(Offset(w * dx, h * dy), w * 0.055), y);
      }
      return;
    }
    // Union Flag (simplified, drawn on a square badge).
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF012169));
    final white = Paint()
      ..color = Colors.white
      ..strokeWidth = w * 0.2;
    final red = Paint()
      ..color = const Color(0xFFC8102E)
      ..strokeWidth = w * 0.07;
    canvas.drawLine(Offset.zero, Offset(w, h), white);
    canvas.drawLine(Offset(w, 0), Offset(0, h), white);
    canvas.drawLine(Offset.zero, Offset(w, h), red);
    canvas.drawLine(Offset(w, 0), Offset(0, h), red);
    canvas.drawRect(Rect.fromCenter(center: Offset(w / 2, h / 2), width: w * 0.32, height: h), Paint()..color = Colors.white);
    canvas.drawRect(Rect.fromCenter(center: Offset(w / 2, h / 2), width: w, height: h * 0.32), Paint()..color = Colors.white);
    canvas.drawRect(Rect.fromCenter(center: Offset(w / 2, h / 2), width: w * 0.18, height: h), Paint()..color = const Color(0xFFC8102E));
    canvas.drawRect(Rect.fromCenter(center: Offset(w / 2, h / 2), width: w, height: h * 0.18), Paint()..color = const Color(0xFFC8102E));
  }

  @override
  bool shouldRepaint(covariant _FlagPainter old) => old.kind != kind;
}

enum SceneKind { london, pagoda, globe }

/// Full-bleed illustrated scene used for headers and academy cards.
class Scene extends StatelessWidget {
  const Scene(this.kind, {super.key, this.child});
  final SceneKind kind;
  final Widget? child;
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ScenePainter(kind), child: child ?? const SizedBox.expand());
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.kind);
  final SceneKind kind;

  @override
  void paint(Canvas canvas, Size s) {
    switch (kind) {
      case SceneKind.london:
        _london(canvas, s);
      case SceneKind.pagoda:
        _pagoda(canvas, s);
      case SceneKind.globe:
        _globe(canvas, s);
    }
  }

  void _london(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3D6FC4), Color(0xFF9CC3F0), Color(0xFFE9D8C4)],
            stops: [0, 0.6, 1],
          ).createShader(Offset.zero & s));
    final stone = Paint()..color = const Color(0xFF6E5A47);
    final stoneDark = Paint()..color = const Color(0xFF4E3F33);
    // Palace building with spires along the bottom.
    final base = h * 0.72;
    c.drawRect(Rect.fromLTRB(0, base, w * 0.72, h * 0.86), stone);
    for (var x = 0.02; x < 0.7; x += 0.055) {
      final px = w * x;
      final top = base - h * (0.05 + 0.03 * ((x * 37) % 1));
      c.drawRect(Rect.fromLTRB(px, top, px + w * 0.014, base), stoneDark);
      c.drawPath(
          Path()
            ..moveTo(px - w * 0.002, top)
            ..lineTo(px + w * 0.007, top - h * 0.05)
            ..lineTo(px + w * 0.016, top)
            ..close(),
          stoneDark);
    }
    for (var x = 0.03; x < 0.7; x += 0.03) {
      c.drawRect(Rect.fromLTWH(w * x, base + h * 0.035, w * 0.012, h * 0.04), Paint()..color = const Color(0xFF3B3027));
    }
    // Clock tower.
    final tx = w * 0.8, tw = w * 0.1;
    c.drawRect(Rect.fromLTRB(tx - tw / 2, h * 0.3, tx + tw / 2, h * 0.86), stone);
    c.drawRect(Rect.fromLTRB(tx - tw * 0.62, h * 0.26, tx + tw * 0.62, h * 0.42), stoneDark);
    c.drawCircle(Offset(tx, h * 0.34), tw * 0.42, Paint()..color = const Color(0xFFF4E7C8));
    final hand = Paint()
      ..color = const Color(0xFF2B231C)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(tx, h * 0.34), Offset(tx, h * 0.34 - tw * 0.3), hand);
    c.drawLine(Offset(tx, h * 0.34), Offset(tx + tw * 0.22, h * 0.34), hand);
    c.drawPath(
        Path()
          ..moveTo(tx - tw * 0.62, h * 0.26)
          ..lineTo(tx, h * 0.08)
          ..lineTo(tx + tw * 0.62, h * 0.26)
          ..close(),
        stoneDark);
    c.drawLine(Offset(tx, h * 0.08), Offset(tx, h * 0.03), hand);
    // River.
    c.drawRect(
        Rect.fromLTRB(0, h * 0.86, w, h),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF5B7FA8), Color(0xFF2E4A6E)],
          ).createShader(Rect.fromLTRB(0, h * 0.86, w, h)));
  }

  void _pagoda(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7FB4E8), Color(0xFFF7B98A), Color(0xFFF59E6B)],
            stops: [0, 0.62, 1],
          ).createShader(Offset.zero & s));
    c.drawCircle(Offset(w * 0.2, h * 0.62), w * 0.09, Paint()..color = const Color(0xFFFFE3A3).withValues(alpha: 0.9));
    final hill = Paint()..color = const Color(0xFF8A6FA8).withValues(alpha: 0.55);
    c.drawPath(
        Path()
          ..moveTo(0, h * 0.78)
          ..quadraticBezierTo(w * 0.2, h * 0.58, w * 0.42, h * 0.74)
          ..quadraticBezierTo(w * 0.7, h * 0.56, w, h * 0.72)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        hill);
    // Pagoda tiers.
    final cx = w * 0.66;
    final red = Paint()..color = const Color(0xFFC53A22);
    final roof = Paint()..color = const Color(0xFF3A2A2A);
    final gold = Paint()..color = const Color(0xFFE7B43A);
    var y = h * 0.86;
    var tierW = w * 0.34;
    for (var i = 0; i < 4; i++) {
      final th = h * 0.11;
      c.drawRect(Rect.fromCenter(center: Offset(cx, y - th / 2), width: tierW * 0.62, height: th), red);
      for (var k = -2; k <= 2; k++) {
        c.drawRect(Rect.fromCenter(center: Offset(cx + k * tierW * 0.12, y - th / 2), width: tierW * 0.03, height: th), Paint()..color = const Color(0xFF8E2716));
      }
      final ry = y - th;
      c.drawPath(
          Path()
            ..moveTo(cx - tierW * 0.62, ry + h * 0.01)
            ..quadraticBezierTo(cx - tierW * 0.4, ry - h * 0.01, cx - tierW * 0.3, ry - h * 0.045)
            ..lineTo(cx + tierW * 0.3, ry - h * 0.045)
            ..quadraticBezierTo(cx + tierW * 0.4, ry - h * 0.01, cx + tierW * 0.62, ry + h * 0.01)
            ..close(),
          roof);
      c.drawRect(Rect.fromLTRB(cx - tierW * 0.3, ry - h * 0.05, cx + tierW * 0.3, ry - h * 0.044), gold);
      y = ry - h * 0.045;
      tierW *= 0.8;
    }
    c.drawRect(Rect.fromCenter(center: Offset(cx, y - h * 0.05), width: w * 0.012, height: h * 0.1), gold);
    // Water.
    c.drawRect(Rect.fromLTRB(0, h * 0.88, w, h), Paint()..color = const Color(0xFF6C7FB5).withValues(alpha: 0.6));
  }

  void _globe(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF081B45), AppColors.navy, Color(0xFF0B3A7A)],
          ).createShader(Offset.zero & s));
    final rnd = math.Random(7);
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.7);
    for (var i = 0; i < 60; i++) {
      c.drawCircle(Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * 0.6), rnd.nextDouble() * 1.3 + 0.2, starPaint);
    }
    final center = Offset(w / 2, h * 1.18);
    final r = w * 0.95;
    c.drawCircle(center, r + 18, Paint()..color = const Color(0xFF4FA3FF).withValues(alpha: 0.25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20));
    c.drawCircle(
        center,
        r,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.2, -0.9),
            radius: 1.0,
            colors: [Color(0xFF3E8EE8), Color(0xFF0D3C86), Color(0xFF061B44)],
          ).createShader(Rect.fromCircle(center: center, radius: r)));
    final land = Paint()..color = const Color(0xFF3FA36A).withValues(alpha: 0.75);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: r)));
    c.drawOval(Rect.fromCenter(center: Offset(w * 0.3, h * 0.82), width: w * 0.36, height: h * 0.12), land);
    c.drawOval(Rect.fromCenter(center: Offset(w * 0.72, h * 0.86), width: w * 0.42, height: h * 0.14), land);
    c.drawOval(Rect.fromCenter(center: Offset(w * 0.55, h * 0.96), width: w * 0.3, height: h * 0.1), land);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) => old.kind != kind;
}

/// A friendly illustrated examiner (not a photo of a real person).
class ExaminerArt extends StatelessWidget {
  const ExaminerArt({super.key});
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ExaminerPainter(), child: const SizedBox.expand());
}

class _ExaminerPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFE6EEF9), Color(0xFFCFDDF2)], begin: Alignment.topCenter, end: Alignment.bottomCenter)
              .createShader(Offset.zero & s));
    final cx = w / 2;
    final head = h * 0.2;
    // Shoulders / jacket.
    c.drawPath(
        Path()
          ..moveTo(cx - w * 0.36, h)
          ..quadraticBezierTo(cx - w * 0.34, h * 0.68, cx, h * 0.66)
          ..quadraticBezierTo(cx + w * 0.34, h * 0.68, cx + w * 0.36, h)
          ..close(),
        Paint()..color = const Color(0xFF1F2E4A));
    c.drawPath(
        Path()
          ..moveTo(cx - w * 0.07, h * 0.67)
          ..lineTo(cx, h * 0.82)
          ..lineTo(cx + w * 0.07, h * 0.67)
          ..close(),
        Paint()..color = Colors.white);
    // Neck and head.
    c.drawRect(Rect.fromCenter(center: Offset(cx, h * 0.62), width: head * 0.5, height: h * 0.1), Paint()..color = const Color(0xFFE9B994));
    // Hair back.
    c.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.44), width: head * 1.35, height: head * 1.75), Paint()..color = const Color(0xFF6B3E26));
    c.drawOval(Rect.fromCenter(center: Offset(cx, h * 0.43), width: head * 1.05, height: head * 1.3), Paint()..color = const Color(0xFFF1C6A2));
    // Fringe.
    c.drawPath(
        Path()
          ..moveTo(cx - head * 0.55, h * 0.42)
          ..quadraticBezierTo(cx - head * 0.4, h * 0.26, cx + head * 0.1, h * 0.3)
          ..quadraticBezierTo(cx + head * 0.55, h * 0.32, cx + head * 0.55, h * 0.44)
          ..quadraticBezierTo(cx + head * 0.2, h * 0.34, cx - head * 0.55, h * 0.42)
          ..close(),
        Paint()..color = const Color(0xFF6B3E26));
    final eye = Paint()..color = const Color(0xFF2B2B2B);
    c.drawCircle(Offset(cx - head * 0.2, h * 0.44), head * 0.05, eye);
    c.drawCircle(Offset(cx + head * 0.2, h * 0.44), head * 0.05, eye);
    c.drawArc(Rect.fromCenter(center: Offset(cx, h * 0.5), width: head * 0.36, height: head * 0.18), 0.2, math.pi - 0.4, false,
        Paint()
          ..color = const Color(0xFFB5524A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
