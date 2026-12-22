import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/account.dart';
import '../../core/services/backend.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import 'games_screens.dart';

// Learn & Play: two big game cards, then a topic path for each game.

const _bgTop = Color(0xFF1E5BFF);
const _bgMid = Color(0xFF3B7BFF);
const _panel = Color(0xFF0F2A78);
const _panelDeep = Color(0xFF0A1F5C);
const _amber = Color(0xFFFFC53D);

int _best(AppData d, String k) => int.tryParse(d.drafts['game.$k'] ?? '') ?? 0;

/// Stars earned from a quiz score out of 100.
int quizStars(int best) => best >= 90 ? 3 : (best >= 75 ? 2 : (best >= 50 ? 1 : 0));

/// Stars earned from a Hangman best streak.
int hangmanStars(int streak) => streak >= 12 ? 3 : (streak >= 7 ? 2 : (streak >= 3 ? 1 : 0));

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFEFF4FF),
        body: Stack(children: [
          Container(
            height: 380,
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_bgTop, _bgMid, Color(0xFF6FA4FF)]),
            ),
          ),
          const Positioned(top: -60, right: -40, child: _Bubble(180, 0.10)),
          const Positioned(top: 150, left: -50, child: _Bubble(130, 0.08)),
          const Positioned(top: 70, right: 40, child: _Sparkle(16)),
          const Positioned(top: 120, left: 26, child: _Sparkle(10)),
          const Positioned(top: 30, left: 170, child: _Sparkle(8)),
          SafeArea(child: child),
        ]),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.size, this.alpha);
  final double size, alpha;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: alpha)),
      );
}

/// A gently twinkling star.
class _Sparkle extends StatefulWidget {
  const _Sparkle(this.size);
  final double size;
  @override
  State<_Sparkle> createState() => _SparkleState();
}

class _SparkleState extends State<_Sparkle> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: 1400 + (widget.size * 60).round()))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.35, end: 1.0).animate(_c),
        child: Icon(Icons.auto_awesome, size: widget.size * 1.6, color: widget.size > 12 ? _amber : Colors.white),
      );
}

/// Moves its child slowly up and down.
class _Float extends StatefulWidget {
  const _Float({required this.child});
  final Widget child;
  @override
  State<_Float> createState() => _FloatState();
}

class _FloatState extends State<_Float> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) => Transform.translate(offset: Offset(0, -5 + 10 * Curves.easeInOut.transform(_c.value)), child: child),
        child: widget.child,
      );
}

/// Fades and lifts its child in, after [index] short steps.
class _Enter extends StatelessWidget {
  const _Enter({required this.index, required this.child});
  final int index;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 420 + index * 90),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Opacity(opacity: v.clamp(0.0, 1.0), child: Transform.translate(offset: Offset(0, 24 * (1 - v)), child: child)),
        child: child,
      );
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle, required this.art, this.back = false, this.trailing});
  final String title, subtitle;
  final Widget art;
  final bool back;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 16, 6),
        child: Row(children: [
          if (back)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Material(
                color: Colors.white.withValues(alpha: 0.2),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => context.canPop() ? context.pop() : context.go('/'),
                  child: const Padding(padding: EdgeInsets.all(10), child: Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18)),
                ),
              ),
            ),
          _Float(child: art),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.3)),
              Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.92), fontSize: 13.5, fontWeight: FontWeight.w500)),
            ]),
          ),
          ?trailing,
        ]),
      );
}

class _Emoji extends StatelessWidget {
  const _Emoji(this.e, {this.size = 40});
  final String e;
  final double size;
  @override
  Widget build(BuildContext context) => Text(e, style: TextStyle(fontSize: size, height: 1.1));
}

class _BestPill extends StatelessWidget {
  const _BestPill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const _Emoji('🏆', size: 16),
          const SizedBox(width: 6),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12.5)),
        ]),
      );
}

// ===========================================================================
// Learn & Play home

class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    return _Backdrop(
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        const _Header(
          back: true,
          title: 'Learn & Play',
          subtitle: 'Study with fun, anytime, anywhere!',
          art: _Emoji('🎓', size: 46),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: _Enter(
                index: 0,
                child: _GameCard(
                  title: 'Quiz',
                  subtitle: 'Test your knowledge',
                  colors: const [Color(0xFF4F8DFF), Color(0xFF2456F0)],
                  art: const _QuizArt(),
                  pill: '${quizModes.length - 1 + generalModes.length} Topics',
                  pillIcon: Icons.menu_book_rounded,
                  onTap: () => context.push('/games/quiz'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Enter(
                index: 1,
                child: _GameCard(
                  title: 'Hangman',
                  subtitle: 'Guess the word',
                  colors: const [Color(0xFFB57BFF), Color(0xFF7A3FF0)],
                  art: const _HangmanArt(),
                  pill: '${hangmanSources.length} Categories',
                  pillIcon: Icons.sports_esports_rounded,
                  onTap: () => context.push('/games/hangman'),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        _Enter(
          index: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: const Color(0xFF1E5BFF).withValues(alpha: 0.12), blurRadius: 18, offset: const Offset(0, 8))],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Your records', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F1B3D))),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _Record(emoji: '🏆', value: '${_best(d, 'quiz.best')}/100', label: 'Best quiz score', color: const Color(0xFF2456F0))),
                  const SizedBox(width: 10),
                  Expanded(child: _Record(emoji: '🔥', value: '${_best(d, 'hangman.best')}', label: 'Best Hangman streak', color: const Color(0xFF7A3FF0))),
                ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Record extends StatelessWidget {
  const _Record({required this.emoji, required this.value, required this.label, required this.color});
  final String emoji, value, label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          _Emoji(emoji, size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color)),
              Text(label, maxLines: 2, style: const TextStyle(fontSize: 11.5, color: Color(0xFF5B6B8C), fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      );
}

class _GameCard extends StatefulWidget {
  const _GameCard({required this.title, required this.subtitle, required this.colors, required this.art, required this.pill, required this.pillIcon, required this.onTap});
  final String title, subtitle, pill;
  final List<Color> colors;
  final Widget art;
  final IconData pillIcon;
  final VoidCallback onTap;
  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: Container(
            height: 250,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: widget.colors),
              border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1.5),
              boxShadow: [BoxShadow(color: widget.colors.last.withValues(alpha: 0.45), blurRadius: 22, offset: const Offset(0, 10))],
            ),
            child: Stack(children: [
              // glossy highlight
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 110,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)]),
                  ),
                ),
              ),
              Positioned(top: 18, right: 16, child: Icon(Icons.auto_awesome, color: Colors.white.withValues(alpha: 0.5), size: 18)),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(height: 104, child: Center(child: _Float(child: widget.art))),
                  const Spacer(),
                  Row(children: [
                    Expanded(
                      child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900)),
                    ),
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8)]),
                      child: Icon(Icons.chevron_right_rounded, color: widget.colors.last, size: 26),
                    ),
                  ]),
                  Text(widget.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(14)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(widget.pillIcon, color: Colors.white, size: 15),
                      const SizedBox(width: 5),
                      Text(widget.pill, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      );
}

class _QuizArt extends StatelessWidget {
  const _QuizArt();
  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 96,
        height: 96,
        child: Stack(clipBehavior: Clip.none, children: [
          Center(child: _Emoji('📋', size: 70)),
          Positioned(right: 0, top: 2, child: _Emoji('❓', size: 32)),
        ]),
      );
}

class _HangmanArt extends StatelessWidget {
  const _HangmanArt();
  @override
  Widget build(BuildContext context) => SizedBox(
        width: 120,
        height: 100,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(left: 4, top: 0, bottom: 0, width: 60, child: CustomPaint(painter: _GallowsPainter())),
          const Positioned(left: 22, top: 26, child: _Emoji('🧍', size: 40)),
          Positioned(
            right: 0,
            bottom: 4,
            child: Row(children: [
              for (final (i, l) in const [(0, 'A'), (1, 'B'), (2, 'C')])
                Transform.rotate(
                  angle: (i - 1) * 0.18,
                  child: Container(
                    margin: const EdgeInsets.only(left: 2),
                    width: 22,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 2))],
                    ),
                    child: Text(l, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF2456F0), fontSize: 14)),
                  ),
                ),
            ]),
          ),
        ]),
      );
}

class _GallowsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final wood = Paint()
      ..color = const Color(0xFFC98A3D)
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final w = size.width, h = size.height;
    canvas.drawLine(Offset(4, h - 4), Offset(w * 0.8, h - 4), wood);
    canvas.drawLine(Offset(12, h - 4), const Offset(12, 6), wood);
    canvas.drawLine(const Offset(12, 6), Offset(w * 0.72, 6), wood);
    canvas.drawLine(const Offset(12, 26), const Offset(30, 6), wood..strokeWidth = 5);
    canvas.drawLine(
      Offset(w * 0.68, 6),
      Offset(w * 0.68, 26),
      Paint()
        ..color = const Color(0xFF8A5A2B)
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ===========================================================================
// Topic path (Quiz, General Knowledge, Hangman)

class _Node {
  const _Node({required this.topic, required this.sub, required this.stars, required this.onTap});
  final PlayTopic topic;
  final String sub;
  final int stars;
  final VoidCallback onTap;
}

class _TopicScreen extends StatelessWidget {
  const _TopicScreen({
    required this.title,
    required this.subtitle,
    required this.art,
    required this.best,
    required this.nodes,
    this.last,
    this.footer,
    this.note,
  });
  final String title, subtitle, best;
  final Widget art;
  final List<_Node> nodes;
  final String? last;
  final Widget? footer;
  final String? note;

  @override
  Widget build(BuildContext context) => _Backdrop(
        child: ListView(padding: const EdgeInsets.only(bottom: 20), children: [
          _Header(back: true, title: title, subtitle: subtitle, art: art, trailing: _BestPill(best)),
          const SizedBox(height: 10),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_panel, _panelDeep]),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [BoxShadow(color: _panelDeep.withValues(alpha: 0.45), blurRadius: 24, offset: const Offset(0, 10))],
            ),
            child: Column(children: [
              _Path(nodes: nodes, last: last),
              if (footer != null) ...[const SizedBox(height: 10), footer!],
            ]),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
              child: Text(note!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF5B6B8C), fontSize: 12.5, height: 1.35)),
            ),
        ]),
      );
}

/// Nodes laid out two per row in a snake (left → right, down, right → left…),
/// joined by glowing lines.
class _Path extends StatelessWidget {
  const _Path({required this.nodes, this.last});
  final List<_Node> nodes;
  final String? last;

  static const _rowH = 178.0;
  static const _tileTop = 50.0; // stars + CONTINUE space above each tile
  static const _tileH = 92.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final rows = (nodes.length / 2).ceil();
        final colW = w / 2;
        Offset center(int i) {
          final row = i ~/ 2;
          final leftToRight = row.isEven;
          final col = (i % 2 == 0) == leftToRight ? 0 : 1;
          return Offset(colW * col + colW / 2, row * _rowH + _tileTop + _tileH / 2);
        }

        return SizedBox(
          height: rows * _rowH,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: CustomPaint(painter: _PathPainter([for (var i = 0; i < nodes.length; i++) center(i)], tileW: min(118, colW - 28), tileH: _tileH))),
            for (var i = 0; i < nodes.length; i++)
              Positioned(
                left: center(i).dx - colW / 2,
                top: (i ~/ 2) * _rowH,
                width: colW,
                height: _rowH,
                child: _Enter(index: i, child: _NodeView(node: nodes[i], tileW: min(118, colW - 28), tileH: _tileH, isLast: nodes[i].topic.$1 == last)),
              ),
          ]),
        );
      });
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.centers, {required this.tileW, required this.tileH});
  final List<Offset> centers;
  final double tileW, tileH;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    for (var i = 0; i + 1 < centers.length; i++) {
      final a = centers[i], b = centers[i + 1];
      if ((a.dy - b.dy).abs() < 1) {
        path
          ..moveTo(a.dx + (b.dx > a.dx ? tileW / 2 : -tileW / 2), a.dy)
          ..lineTo(b.dx + (b.dx > a.dx ? -tileW / 2 : tileW / 2), b.dy);
      } else if ((a.dx - b.dx).abs() < 1) {
        // same column, next row: loop round the outside edge
        final right = a.dx > size.width / 2;
        final edge = right ? size.width - 4 : 4.0;
        final sx = a.dx + (right ? tileW / 2 : -tileW / 2);
        const r = 26.0;
        final dir = right ? 1.0 : -1.0;
        path
          ..moveTo(sx, a.dy)
          ..lineTo(edge - dir * r, a.dy)
          ..quadraticBezierTo(edge, a.dy, edge, a.dy + r)
          ..lineTo(edge, b.dy - r)
          ..quadraticBezierTo(edge, b.dy, edge - dir * r, b.dy)
          ..lineTo(sx, b.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF4F9BFF).withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFF7DB8FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.centers != centers;
}

class _NodeView extends StatefulWidget {
  const _NodeView({required this.node, required this.tileW, required this.tileH, required this.isLast});
  final _Node node;
  final double tileW, tileH;
  final bool isLast;
  @override
  State<_NodeView> createState() => _NodeViewState();
}

class _NodeViewState extends State<_NodeView> with SingleTickerProviderStateMixin {
  late final _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  bool _down = false;

  @override
  void initState() {
    super.initState();
    if (widget.isLast) _glow.repeat(reverse: true);
  }

  @override
  void dispose() {
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.node;
    final (_, label, emoji, color) = n.topic;
    return Column(children: [
      SizedBox(
        height: 50,
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.bottomCenter, children: [
          // three stars in an arc
          Positioned(
            bottom: 2,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var s = 0; s < 3; s++)
                Padding(
                  padding: EdgeInsets.only(bottom: s == 1 ? 6 : 0, left: 3, right: 3),
                  child: Icon(Icons.star_rounded, size: s == 1 ? 24 : 20, color: s < n.stars ? _amber : Colors.white.withValues(alpha: 0.28)),
                ),
            ]),
          ),
          if (widget.isLast)
            Positioned(
              top: -8,
              child: _Float(
                child: Column(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF6FC3FF), Color(0xFF3D8BFF)]),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
                    ),
                    child: const Text('CONTINUE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.6)),
                  ),
                ]),
              ),
            ),
        ]),
      ),
      GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: n.onTap,
        child: AnimatedScale(
          scale: _down ? 0.92 : 1,
          duration: const Duration(milliseconds: 110),
          child: AnimatedBuilder(
            animation: _glow,
            builder: (_, child) => Container(
              width: widget.tileW,
              height: widget.tileH,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(color, Colors.white, 0.25)!.withValues(alpha: 0.55), const Color(0xFF16307F)],
                ),
                border: Border.all(color: widget.isLast ? Colors.white.withValues(alpha: 0.75) : color.withValues(alpha: 0.7), width: widget.isLast ? 2 : 1.3),
                boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35 + 0.35 * _glow.value), blurRadius: 14 + 10 * _glow.value)],
              ),
              child: child,
            ),
            child: Stack(children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: widget.tileH * 0.45,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)]),
                  ),
                ),
              ),
              Center(child: _Emoji(emoji, size: 46)),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 6),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5, height: 1.15)),
      ),
      Text(n.sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11.5, fontWeight: FontWeight.w600)),
    ]);
  }
}

/// The other game, shown at the bottom of a topic path.
class _OtherGame extends StatelessWidget {
  const _OtherGame({required this.emoji, required this.title, required this.subtitle, required this.stat, required this.onTap});
  final String emoji, title, subtitle, stat;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white.withValues(alpha: 0.14))),
            child: Row(children: [
              _Emoji(emoji, size: 34),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
                  Text(subtitle, maxLines: 2, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
                child: Text(stat, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11.5)),
              ),
              const Icon(Icons.chevron_right_rounded, color: Colors.white),
            ]),
          ),
        ),
      );
}

// ===========================================================================

class QuizTopicsScreen extends ConsumerWidget {
  const QuizTopicsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final last = d.drafts['game.quiz.last'];
    final genBest = generalModes.map((m) => _best(d, 'quiz.best.${m.$1}')).fold(0, max);
    return _TopicScreen(
      title: 'Quiz',
      subtitle: 'Choose a topic and start learning!',
      art: const _Emoji('📋', size: 40),
      best: 'Best: ${_best(d, 'quiz.best')}/100',
      last: last != null && last.startsWith('gen-') ? 'general' : last,
      nodes: [
        for (final m in quizModes)
          if (m.$1 == 'general')
            _Node(topic: m, sub: '${generalModes.length} topics', stars: quizStars(genBest), onTap: () => context.push('/games/general'))
          else
            _Node(
              topic: m,
              sub: 'Best ${_best(d, 'quiz.best.${m.$1}')}/100',
              stars: quizStars(_best(d, 'quiz.best.${m.$1}')),
              onTap: () => context.push('/games/quiz/${m.$1}'),
            ),
      ],
      footer: _OtherGame(
        emoji: '🔤',
        title: 'Hangman',
        subtitle: 'Guess the word from the clue before the bridge falls',
        stat: 'Best streak ${_best(d, 'hangman.best')}',
        onTap: () => context.pushReplacement('/games/hangman'),
      ),
      note: 'Diplomatic Dictionary mixes English definitions with Khmer ↔ English. General Knowledge questions come from Library Resources.',
    );
  }
}

/// How many published General Knowledge documents each topic has.
final generalTopicCounts = FutureProvider.autoDispose<Map<String, int>>((ref) async {
  if (!Backend.signedIn) return const {};
  var admin = false;
  try {
    admin = await ref.read(isAdminProvider.future);
  } catch (_) {}
  try {
    var q = Supabase.instance.client.from('library_items').select('subcategory').eq('category', 'general').eq('status', 'ready');
    if (!admin) q = q.eq('published', true);
    final rows = await q;
    final out = <String, int>{};
    for (final r in rows) {
      final k = '${r['subcategory']}';
      out[k] = (out[k] ?? 0) + 1;
    }
    return out;
  } catch (_) {
    return const {};
  }
});

class GeneralTopicsScreen extends ConsumerWidget {
  const GeneralTopicsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final counts = ref.watch(generalTopicCounts).value;
    final genBest = generalModes.map((m) => _best(d, 'quiz.best.${m.$1}')).fold(0, max);
    String docs(String id) {
      if (counts == null) return '';
      final n = counts[id.substring(4)] ?? 0;
      return n == 0 ? ' · soon' : ' · $n doc${n == 1 ? '' : 's'}';
    }

    return _TopicScreen(
      title: 'General Knowledge',
      subtitle: 'Pick a topic to explore',
      art: const _Emoji('💡', size: 40),
      best: 'Best: $genBest/100',
      last: d.drafts['game.quiz.last'],
      nodes: [
        for (final m in generalModes)
          _Node(
            topic: m,
            sub: 'Best ${_best(d, 'quiz.best.${m.$1}')}/100${docs(m.$1)}',
            stars: quizStars(_best(d, 'quiz.best.${m.$1}')),
            onTap: () => context.push('/games/quiz/${m.$1}'),
          ),
      ],
      note: Backend.signedIn
          ? 'Questions are written from General Knowledge documents in Library Resources, sorted by topic.'
          : 'Sign in to play with questions from Library Resources.',
    );
  }
}

class HangmanTopicsScreen extends ConsumerWidget {
  const HangmanTopicsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    return _TopicScreen(
      title: 'Hangman',
      subtitle: 'Choose a category and guess the word!',
      art: const _Emoji('🔤', size: 40),
      best: 'Streak: ${_best(d, 'hangman.best')}',
      last: d.drafts['game.hangman.last'],
      nodes: [
        for (final m in hangmanSources)
          _Node(
            topic: m,
            sub: 'Best streak ${_best(d, 'hangman.best.${m.$1}')}',
            stars: hangmanStars(_best(d, 'hangman.best.${m.$1}')),
            onTap: () => context.push('/games/hangman/${m.$1}'),
          ),
      ],
      footer: _OtherGame(
        emoji: '📋',
        title: 'Quiz',
        subtitle: 'Test your knowledge, 10 to 50 questions',
        stat: 'Best ${_best(d, 'quiz.best')}/100',
        onTap: () => context.pushReplacement('/games/quiz'),
      ),
      note: 'All (mixed) also includes words from Library documents filed under Others.',
    );
  }
}
