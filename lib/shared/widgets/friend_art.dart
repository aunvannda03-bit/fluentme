import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Friendly illustrated robot used on the Home "Talk with AI" card.
class RobotArt extends StatelessWidget {
  const RobotArt({super.key, this.size = 90});
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _RobotPainter());
}

class _RobotPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    Offset p(double x, double y) => Offset(w * x, w * y);
    // glow
    c.drawCircle(p(0.5, 0.52), w * 0.48, Paint()..shader = RadialGradient(colors: [const Color(0xFF7CC4FF).withValues(alpha: 0.55), Colors.transparent]).createShader(Rect.fromCircle(center: p(0.5, 0.52), radius: w * 0.48)));
    // antenna
    c.drawLine(p(0.5, 0.2), p(0.5, 0.08), Paint()
      ..color = const Color(0xFFB9C9E8)
      ..strokeWidth = w * 0.035
      ..strokeCap = StrokeCap.round);
    c.drawCircle(p(0.5, 0.07), w * 0.05, Paint()..color = const Color(0xFFFFC43D));
    // ears
    final ear = Paint()..color = const Color(0xFF2F7BFF);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.1, w * 0.36, w * 0.1, w * 0.2), Radius.circular(w * 0.04)), ear);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.8, w * 0.36, w * 0.1, w * 0.2), Radius.circular(w * 0.04)), ear);
    // head
    final head = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.17, w * 0.18, w * 0.66, w * 0.56), Radius.circular(w * 0.2));
    c.drawRRect(head, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white, Color(0xFFDCE6F7)]).createShader(head.outerRect));
    // visor
    final visor = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.25, w * 0.3, w * 0.5, w * 0.3), Radius.circular(w * 0.14));
    c.drawRRect(visor, Paint()..shader = const LinearGradient(colors: [Color(0xFF0B2A6E), Color(0xFF1450E0)]).createShader(visor.outerRect));
    // eyes
    final eye = Paint()..color = const Color(0xFF7CE7FF);
    c.drawOval(Rect.fromCenter(center: p(0.39, 0.43), width: w * 0.09, height: w * 0.11), eye);
    c.drawOval(Rect.fromCenter(center: p(0.61, 0.43), width: w * 0.09, height: w * 0.11), eye);
    // smile
    c.drawArc(Rect.fromCenter(center: p(0.5, 0.49), width: w * 0.16, height: w * 0.09), 0.2, math.pi - 0.4, false, Paint()
      ..color = const Color(0xFF7CE7FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025
      ..strokeCap = StrokeCap.round);
    // body
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.28, w * 0.76, w * 0.44, w * 0.2), Radius.circular(w * 0.08));
    c.drawRRect(body, Paint()..color = const Color(0xFFDCE6F7));
    c.drawCircle(p(0.5, 0.86), w * 0.04, Paint()..color = const Color(0xFF2F7BFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Illustrated avatar for the AI friend (not a photo of a real person).
class FriendAvatar extends StatelessWidget {
  const FriendAvatar({super.key, required this.male, this.size = 120});
  final bool male;
  final double size;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _FriendPainter(male));
}

class _FriendPainter extends CustomPainter {
  _FriendPainter(this.male);
  final bool male;
  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    Offset p(double x, double y) => Offset(w * x, w * y);
    final bg = Rect.fromLTWH(0, 0, w, w);
    c.save();
    c.clipPath(Path()..addOval(bg));
    c.drawRect(bg, Paint()..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: male ? const [Color(0xFF4F8DFF), Color(0xFF1B3F86)] : const [Color(0xFFFF9EC4), Color(0xFFB84A8A)],
    ).createShader(bg));
    const skin = Color(0xFFE9B48E);
    final hair = Paint()..color = male ? const Color(0xFF1E1A1A) : const Color(0xFF3B2320);
    // long hair behind (female)
    if (!male) {
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.24, w * 0.28, w * 0.52, w * 0.56), Radius.circular(w * 0.22)), hair);
    }
    // shoulders / clothes
    final cloth = Paint()..color = male ? const Color(0xFF0E2A5E) : const Color(0xFFFFFFFF);
    c.drawOval(Rect.fromLTWH(w * 0.12, w * 0.78, w * 0.76, w * 0.5), cloth);
    if (male) {
      // shirt collar and tie
      c.drawPath(Path()
        ..moveTo(w * 0.42, w * 0.8)
        ..lineTo(w * 0.5, w * 0.9)
        ..lineTo(w * 0.58, w * 0.8)
        ..close(), Paint()..color = Colors.white);
      c.drawPath(Path()
        ..moveTo(w * 0.48, w * 0.86)
        ..lineTo(w * 0.52, w * 0.86)
        ..lineTo(w * 0.535, w * 1.0)
        ..lineTo(w * 0.465, w * 1.0)
        ..close(), Paint()..color = const Color(0xFFF5A623));
    }
    // neck
    c.drawRect(Rect.fromLTWH(w * 0.44, w * 0.66, w * 0.12, w * 0.14), Paint()..color = skin);
    // face
    c.drawOval(Rect.fromLTWH(w * 0.32, w * 0.3, w * 0.36, w * 0.42), Paint()..color = skin);
    // hair top
    if (male) {
      c.drawPath(Path()
        ..moveTo(w * 0.31, w * 0.46)
        ..cubicTo(w * 0.28, w * 0.22, w * 0.62, w * 0.16, w * 0.7, w * 0.36)
        ..lineTo(w * 0.69, w * 0.46)
        ..cubicTo(w * 0.62, w * 0.36, w * 0.46, w * 0.38, w * 0.31, w * 0.46)
        ..close(), hair);
    } else {
      c.drawPath(Path()
        ..moveTo(w * 0.3, w * 0.5)
        ..cubicTo(w * 0.26, w * 0.2, w * 0.74, w * 0.2, w * 0.7, w * 0.5)
        ..cubicTo(w * 0.64, w * 0.36, w * 0.5, w * 0.34, w * 0.42, w * 0.38)
        ..cubicTo(w * 0.38, w * 0.42, w * 0.34, w * 0.46, w * 0.3, w * 0.5)
        ..close(), hair);
    }
    // eyes
    final eye = Paint()..color = const Color(0xFF2A1E1A);
    c.drawCircle(p(0.43, 0.52), w * 0.018, eye);
    c.drawCircle(p(0.57, 0.52), w * 0.018, eye);
    // smile
    c.drawArc(Rect.fromCenter(center: p(0.5, 0.6), width: w * 0.1, height: w * 0.06), 0.15, math.pi - 0.3, false, Paint()
      ..color = const Color(0xFFB4533E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.014
      ..strokeCap = StrokeCap.round);
    // cheeks
    final cheek = Paint()..color = const Color(0xFFFF8A80).withValues(alpha: 0.35);
    c.drawCircle(p(0.39, 0.59), w * 0.03, cheek);
    c.drawCircle(p(0.61, 0.59), w * 0.03, cheek);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _FriendPainter old) => old.male != male;
}
