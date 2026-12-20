import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/config/app_info.dart';
import 'art.dart';
import 'premium.dart';

/// Brand intro played once each time the app starts: the icon springs in
/// with a light ring and shimmer, the name appears, then "By Aun Vannda".
class IntroOverlay extends StatefulWidget {
  const IntroOverlay({super.key, required this.child});
  final Widget child;

  /// Off in widget tests so they are not slowed down.
  static bool enabled = !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  State<IntroOverlay> createState() => _IntroOverlayState();
}

class _IntroOverlayState extends State<IntroOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  bool _show = IntroOverlay.enabled;

  @override
  void initState() {
    super.initState();
    if (_show) {
      _c.addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) setState(() => _show = false);
      });
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _seg(double a, double b, [Curve curve = Curves.easeOut]) => curve.transform(((_c.value - a) / (b - a)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => Stack(children: [
        widget.child,
        if (_show)
          Positioned.fill(
            child: GestureDetector(
              onTap: () => _c.animateTo(1, duration: const Duration(milliseconds: 250)),
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final out = 1 - _seg(0.86, 1.0, Curves.easeIn);
                  final pop = _seg(0.0, 0.38, Curves.elasticOut);
                  final ring = _seg(0.1, 0.6);
                  final shimmer = _seg(0.35, 0.7, Curves.easeInOut);
                  final name = _seg(0.42, 0.62);
                  final by = _seg(0.56, 0.76);
                  return Opacity(
                    opacity: out,
                    child: PremiumBackdrop(
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(children: [
                          const Spacer(flex: 5),
                          SizedBox(
                            width: 250,
                            height: 250,
                            child: Stack(alignment: Alignment.center, children: [
                              CustomPaint(size: const Size.square(250), painter: _RingPainter(ring, _c.value)),
                              Transform.scale(
                                scale: 0.35 + 0.65 * pop,
                                child: Opacity(
                                  opacity: _seg(0.0, 0.15),
                                  child: ShaderMask(
                                    blendMode: BlendMode.srcATop,
                                    shaderCallback: (r) => LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [Colors.white.withValues(alpha: 0), Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0)],
                                      stops: [shimmer - 0.15, shimmer, shimmer + 0.15].map((v) => v.clamp(0.0, 1.0)).toList(),
                                    ).createShader(r),
                                    child: const AppIcon(size: 168),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                          const SizedBox(height: 18),
                          Opacity(
                            opacity: name,
                            child: Transform.translate(
                              offset: Offset(0, 18 * (1 - name)),
                              child: const Column(children: [
                                Wordmark(size: 40, light: true),
                                SizedBox(height: 6),
                                Text('English · Chinese · Diplomacy',
                                    style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
                              ]),
                            ),
                          ),
                          const Spacer(flex: 6),
                          Opacity(
                            opacity: by,
                            child: Column(children: [
                              Container(width: 40, height: 2, color: const Color(0xFFF5C518).withValues(alpha: 0.8)),
                              const SizedBox(height: 10),
                              const Text('By $developerName',
                                  style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
                              const SizedBox(height: 2),
                              const Text(developerNameKhmer, style: TextStyle(color: Colors.white70, fontSize: 14)),
                            ]),
                          ),
                          SizedBox(height: 36 + MediaQuery.of(context).padding.bottom),
                        ]),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ]);
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.p, this.t);
  final double p, t;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 8;
    canvas.drawCircle(
      c,
      r + 6,
      Paint()..shader = RadialGradient(colors: [const Color(0xFF3D8BFF).withValues(alpha: 0.45 * p), Colors.transparent]).createShader(Rect.fromCircle(center: c, radius: r + 6)),
    );
    final rect = Rect.fromCircle(center: c, radius: r);
    final start = -math.pi / 2 + t * math.pi * 2.5;
    canvas.drawArc(
      rect,
      start,
      math.pi * 2 * p * 0.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: const [Color(0x00F5C518), Color(0xFFF5C518), Color(0xFF7CC4FF), Color(0x007CC4FF)],
          transform: GradientRotation(start),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.p != p || old.t != t;
}
