import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_drawing/path_drawing.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';

/// Stroke data from Make Me a Hanzi (Arphic Public License), in a 1024-unit
/// box with the y axis pointing up and the baseline at y = -124.
class HanziData {
  HanziData(this.strokes, this.medians);
  final List<Path> strokes;
  final List<List<Offset>> medians;

  static HanziData fromJson(Map<String, dynamic> j) => HanziData(
        [for (final s in j['strokes'] as List) parseSvgPathData(s as String)],
        [
          for (final m in j['medians'] as List)
            [for (final p in m as List) Offset(((p as List)[0] as num).toDouble(), (p[1] as num).toDouble())],
        ],
      );
}

final hanziDataProvider = FutureProvider<Map<String, HanziData>>((ref) async {
  final raw = jsonDecode(await rootBundle.loadString('assets/hanzi/hanzi.json')) as Map<String, dynamic>;
  return {for (final e in raw.entries) e.key: HanziData.fromJson(e.value as Map<String, dynamic>)};
});

class CharactersScreen extends ConsumerStatefulWidget {
  const CharactersScreen({super.key, this.initial});

  /// Character to open first (from a course lesson).
  final String? initial;
  @override
  ConsumerState<CharactersScreen> createState() => _CharactersScreenState();
}

class _CharactersScreenState extends ConsumerState<CharactersScreen> with SingleTickerProviderStateMixin {
  late String _char = hanziInfo.containsKey(widget.initial) ? widget.initial! : hanziInfo.keys.first;
  late final AnimationController _anim = AnimationController(vsync: this, value: 1);
  bool _quiz = false;
  int _current = 0, _mistakes = 0, _missesThisStroke = 0;
  bool _hint = false;
  bool _pointerDown = false;

  /// The stroke being drawn. A notifier repaints only the canvas while the
  /// finger moves, which keeps drawing smooth.
  final _ink = ValueNotifier<List<Offset>>(const []);
  String? _message;
  DateTime _start = DateTime.now();

  @override
  void dispose() {
    _anim.dispose();
    _ink.dispose();
    super.dispose();
  }

  void _select(String c) => setState(() {
        _char = c;
        _quiz = false;
        _anim.value = 1;
        _message = null;
      });

  void _animate(HanziData d) {
    setState(() => _quiz = false);
    _anim
      ..duration = Duration(milliseconds: 750 * d.strokes.length)
      ..forward(from: 0);
  }

  void _startQuiz() => setState(() {
        _quiz = true;
        _current = 0;
        _mistakes = 0;
        _missesThisStroke = 0;
        _hint = false;
        _ink.value = const [];
        _start = DateTime.now();
        _message = 'Draw stroke 1 with your finger.';
      });

  void _checkStroke(HanziData d, double size) {
    final pts = _ink.value;
    _ink.value = const [];
    if (pts.length < 2 || _current >= d.strokes.length) return;
    final s = (size - 2 * _pad) / 1024;
    final user = [for (final p in pts) Offset((p.dx - _pad) / s, 900 - (p.dy - _pad) / s)];
    final median = d.medians[_current];
    double dist(Offset a, Offset b) => (a - b).distance;
    double toPolyline(Offset p) {
      var best = double.infinity;
      for (var i = 0; i < median.length - 1; i++) {
        final a = median[i], b = median[i + 1];
        final ab = b - a;
        final t = ab.distanceSquared == 0 ? 0.0 : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / ab.distanceSquared).clamp(0.0, 1.0);
        best = math.min(best, dist(p, a + ab * t));
      }
      return best;
    }

    final avg = user.map(toPolyline).reduce((a, b) => a + b) / user.length;
    // Generous tolerances: finger drawing on a phone is less precise than a pen.
    final ok = dist(user.first, median.first) < 300 && dist(user.last, median.last) < 300 && avg < 210;
    final n = d.strokes.length;
    setState(() {
      if (ok) {
        _current++;
        _missesThisStroke = 0;
        _hint = false;
        if (_current == n) {
          final score = math.max(0, n - _mistakes);
          _message = _mistakes == 0 ? 'Perfect stroke order!' : '$_mistakes stroke mistake${_mistakes > 1 ? 's' : ''}. Try again or pick another character.';
          ref.read(appProvider.notifier).completeActivity(
                lang: Lang.zh,
                skill: 'characters',
                label: 'Writing $_char',
                start: _start,
                score: score.toDouble(),
                max: n.toDouble(),
                source: ScoreSource.objective,
              );
        } else {
          _message = 'Good. Now stroke ${_current + 1} of $n.';
        }
      } else {
        _mistakes++;
        _missesThisStroke++;
        _hint = _missesThisStroke >= 2;
        _message = _hint ? 'Follow the highlighted stroke, starting at its thick end.' : 'Not quite: check where the stroke starts and which way it goes.';
      }
    });
  }

  static const double _pad = 14;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(hanziDataProvider);
    final (py, meaning) = hanziInfo[_char]!;
    return Scaffold(
      appBar: AppBar(title: const Text('Chinese characters')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(child: Text('Character data could not be loaded.')),
        data: (all) {
          final d = all[_char]!;
          return ListView(
              physics: _pointerDown ? const NeverScrollableScrollPhysics() : null,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
            AppCard(
              child: Column(children: [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(_char, style: const TextStyle(fontSize: 44)),
                  const SizedBox(width: 14),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(py, style: const TextStyle(fontSize: 22, color: AppColors.chinese, fontWeight: FontWeight.w700)),
                    Text(meaning, style: TextStyle(color: mutedText(context))),
                    Text('${d.strokes.length} strokes', style: TextStyle(color: mutedText(context), fontSize: 12.5)),
                  ]),
                  const SizedBox(width: 14),
                  SpeakButton(_char, Lang.zh),
                ]),
                const SizedBox(height: 12),
                LayoutBuilder(builder: (context, c) {
                  final size = math.min(c.maxWidth, 300.0);
                  return SizedBox(
                    width: size,
                    height: size,
                    // Raw pointer events: the page cannot steal the stroke.
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _quiz
                          ? (e) {
                              setState(() => _pointerDown = true);
                              _ink.value = [e.localPosition];
                            }
                          : null,
                      onPointerMove: _quiz ? (e) => _ink.value = [..._ink.value, e.localPosition] : null,
                      onPointerUp: _quiz
                          ? (_) {
                              setState(() => _pointerDown = false);
                              _checkStroke(d, size);
                            }
                          : null,
                      onPointerCancel: _quiz
                          ? (_) {
                              setState(() => _pointerDown = false);
                              _ink.value = const [];
                            }
                          : null,
                      child: RepaintBoundary(
                        child: Stack(children: [
                          AnimatedBuilder(
                            animation: _anim,
                            builder: (context, _) => CustomPaint(
                              size: Size.square(size),
                              painter: _HanziPainter(
                                data: d,
                                pad: _pad,
                                dark: isDark(context),
                                progress: _quiz ? _current.toDouble() : _anim.value * d.strokes.length,
                                hintStroke: _quiz && _hint ? _current : null,
                                showOutline: true,
                              ),
                            ),
                          ),
                          ValueListenableBuilder<List<Offset>>(
                            valueListenable: _ink,
                            builder: (context, pts, _) => CustomPaint(size: Size.square(size), painter: _InkPainter(pts)),
                          ),
                        ]),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 8),
                if (_message != null) Text(_message!, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  OutlinedButton.icon(onPressed: () => _animate(d), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Stroke order')),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.chinese),
                    onPressed: _startQuiz,
                    icon: const Icon(Icons.draw_rounded),
                    label: Text(_quiz ? 'Restart' : 'Write it'),
                  ),
                ]),
              ]),
            ),
            const SectionTitle('Choose a character'),
            GridView.count(
              crossAxisCount: 6,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final c in hanziInfo.keys)
                  Material(
                    color: c == _char ? AppColors.chinese.withValues(alpha: 0.12) : Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: c == _char ? AppColors.chinese : (isDark(context) ? const Color(0xFF2B3A5A) : const Color(0xFFDCE4F0))),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _select(c),
                      child: Center(child: Text(c, style: const TextStyle(fontSize: 24))),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Stroke data: Make Me a Hanzi (Arphic Public License).', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: mutedText(context))),
          ]);
        },
      ),
    );
  }
}

class _HanziPainter extends CustomPainter {
  _HanziPainter({
    required this.data,
    required this.pad,
    required this.dark,
    required this.progress,
    required this.hintStroke,
    required this.showOutline,
  });
  final HanziData data;
  final double pad;
  final bool dark;
  final double progress;
  final int? hintStroke;
  final bool showOutline;

  @override
  void paint(Canvas canvas, Size size) {
    // Tian-zi grid.
    final grid = Paint()
      ..color = dark ? const Color(0xFF2B3A5A) : const Color(0xFFE1E7F0)
      ..strokeWidth = 1;
    final r = Offset.zero & size;
    canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)), grid..style = PaintingStyle.stroke);
    for (final (a, b) in [
      (Offset(size.width / 2, 0), Offset(size.width / 2, size.height)),
      (Offset(0, size.height / 2), Offset(size.width, size.height / 2)),
      (Offset.zero, Offset(size.width, size.height)),
      (Offset(size.width, 0), Offset(0, size.height)),
    ]) {
      _dashed(canvas, a, b, grid);
    }

    final s = (size.width - 2 * pad) / 1024;
    canvas.save();
    canvas.translate(pad, pad);
    canvas.scale(s, -s);
    canvas.translate(0, -900);

    final outline = Paint()..color = dark ? const Color(0xFF26355A) : const Color(0xFFE4E9F2);
    final ink = Paint()..color = dark ? Colors.white : const Color(0xFF13203A);
    final full = progress.floor();
    for (var i = 0; i < data.strokes.length; i++) {
      if (showOutline) canvas.drawPath(data.strokes[i], outline);
      if (i < full) {
        canvas.drawPath(data.strokes[i], ink);
      } else if (i == full && progress - full > 0) {
        _partial(canvas, i, progress - full, ink.color);
      }
    }
    if (hintStroke != null && hintStroke! < data.strokes.length) {
      canvas.drawPath(data.strokes[hintStroke!], Paint()..color = AppColors.amber.withValues(alpha: 0.7));
    }
    canvas.restore();

  }

  void _partial(Canvas canvas, int i, double frac, Color color) {
    final median = data.medians[i];
    if (median.length < 2) return;
    final mp = Path()..moveTo(median.first.dx, median.first.dy);
    for (final o in median.skip(1)) {
      mp.lineTo(o.dx, o.dy);
    }
    final metrics = mp.computeMetrics().toList();
    final total = metrics.fold<double>(0, (a, m) => a + m.length);
    var remaining = total * frac;
    final reveal = Path();
    for (final m in metrics) {
      final take = math.min(remaining, m.length);
      reveal.addPath(m.extractPath(0, take), Offset.zero);
      remaining -= take;
      if (remaining <= 0) break;
    }
    canvas.save();
    canvas.clipPath(data.strokes[i]);
    canvas.drawPath(
        reveal,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 180
          ..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  void _dashed(Canvas c, Offset a, Offset b, Paint p) {
    final len = (b - a).distance;
    final dir = (b - a) / len;
    for (double t = 0; t < len; t += 10) {
      c.drawLine(a + dir * t, a + dir * math.min(t + 5, len), p);
    }
  }

  @override
  bool shouldRepaint(covariant _HanziPainter o) =>
      o.progress != progress || o.hintStroke != hintStroke || o.data != data || o.dark != dark;
}


/// Draws the learner's stroke as a smooth curve.
class _InkPainter extends CustomPainter {
  _InkPainter(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final mid = Offset((points[i].dx + points[i + 1].dx) / 2, (points[i].dy + points[i + 1].dy) / 2);
      path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.chinese
          ..strokeWidth = 10
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(covariant _InkPainter old) => old.points != points;
}
