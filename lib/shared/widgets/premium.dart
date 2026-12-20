import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'common.dart';

/// Premium look from the FluentMe mockups: deep-blue header with a soft
/// globe glow, and a light content sheet with rounded top corners.
abstract final class Premium {
  static const deep = Color(0xFF071A4D);
  static const royal = Color(0xFF1547C8);
  static const sky = Color(0xFF3D8BFF);
  static const sheet = Color(0xFFF1F5FD);
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deep, Color(0xFF0D2E7E), royal],
    stops: [0, 0.55, 1],
  );
  static const button = LinearGradient(colors: [Color(0xFF2F7BFF), Color(0xFF1450E0)]);
}

/// Deep-blue background with a glowing globe and faint stars.
class PremiumBackdrop extends StatelessWidget {
  const PremiumBackdrop({super.key, this.child, this.globe = true});
  final Widget? child;
  final bool globe;
  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(gradient: Premium.gradient),
        child: CustomPaint(painter: _GlowPainter(globe), child: child),
      );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.globe);
  final bool globe;
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(7);
    final star = Paint()..color = Colors.white.withValues(alpha: 0.5);
    for (var i = 0; i < 26; i++) {
      canvas.drawCircle(Offset(r.nextDouble() * size.width, r.nextDouble() * size.height), r.nextDouble() * 1.2 + 0.3, star);
    }
    if (!globe) return;
    final c = Offset(size.width * 0.86, size.height * 0.28);
    final rad = math.min(size.width * 0.42, 170.0);
    canvas.drawCircle(
      c,
      rad * 1.5,
      Paint()..shader = RadialGradient(colors: [Premium.sky.withValues(alpha: 0.38), Colors.transparent]).createShader(Rect.fromCircle(center: c, radius: rad * 1.5)),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.13);
    canvas.drawCircle(c, rad, line..strokeWidth = 1.4);
    canvas.drawLine(c.translate(-rad, 0), c.translate(rad, 0), line);
    for (var i = 1; i < 4; i++) {
      final h = rad * i / 4;
      final w = rad * 2 * math.cos(math.asin(h / rad));
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, -h), width: w, height: w * 0.12), line);
      canvas.drawOval(Rect.fromCenter(center: c.translate(0, h), width: w, height: w * 0.12), line);
    }
    for (final k in [0.25, 0.6, 1.0]) {
      canvas.drawOval(Rect.fromCenter(center: c, width: rad * 2 * k, height: rad * 2), line);
    }
  }

  @override
  bool shouldRepaint(covariant _GlowPainter old) => old.globe != globe;
}

/// A page with a premium header and an overlapping content sheet.
class PremiumPage extends StatelessWidget {
  const PremiumPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.header,
    required this.children,
    this.bottom,
    this.back,
    this.padding = const EdgeInsets.fromLTRB(16, 20, 16, 28),
    this.titleWidget,
  });
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Extra content inside the blue header, below the title.
  final Widget? header;
  final List<Widget> children;

  /// Fixed widget at the bottom (for example a Start button).
  final Widget? bottom;

  /// Show a back button. Defaults to whether the page can pop.
  final bool? back;
  final EdgeInsets padding;
  final Widget? titleWidget;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final canBack = back ?? Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0A1222) : Premium.sheet,
      // Header and sheet live in one Column so the sheet paints ON TOP of
      // the header where they overlap (slivers paint in reverse order).
      body: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          PremiumBackdrop(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 8, 50),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  SizedBox(
                    height: 52,
                    child: Row(children: [
                      if (canBack)
                        IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20))
                      else
                        const SizedBox(width: 48),
                      Expanded(
                        child: titleWidget ??
                            Text(title,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w800)),
                      ),
                      if (actions.isEmpty) const SizedBox(width: 48) else ...actions,
                    ]),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
                      child: Text(subtitle!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w500)),
                    ),
                  if (header != null) Padding(padding: const EdgeInsets.fromLTRB(12, 14, 4, 0), child: header),
                ]),
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(0, -26),
            child: Container(
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF0A1222) : Premium.sheet,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              ),
              padding: padding,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
            ),
          ),
        ]),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 6, 16, 10), child: bottom)),
    );
  }
}

/// Big pill button with the blue gradient used for "Start Learning".
class GradientButton extends StatelessWidget {
  const GradientButton({super.key, required this.label, this.icon = Icons.arrow_forward_rounded, required this.onPressed});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            height: 56,
            decoration: BoxDecoration(
              gradient: Premium.button,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [BoxShadow(color: const Color(0xFF1450E0).withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(28),
              onTap: onPressed,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(label, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Icon(icon, color: Colors.white),
              ]),
            ),
          ),
        ),
      );
}

/// Picture tile used on the English Fluency grid: an illustrated top with a
/// large icon, and a label underneath.
class PictureTile extends StatelessWidget {
  const PictureTile({super.key, required this.icon, required this.color, required this.label, this.selected = false, required this.onTap});
  final IconData icon;
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF142039) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: selected ? const Color(0xFF2F7BFF) : (dark ? const Color(0xFF24324F) : const Color(0xFFE1E9F7)), width: selected ? 2.5 : 1),
        boxShadow: [BoxShadow(color: const Color(0xFF0E2A5E).withValues(alpha: selected ? 0.16 : 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Column(children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Stack(fit: StackFit.expand, children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color.lerp(color, Colors.white, 0.35)!, color, Color.lerp(color, Premium.deep, 0.45)!],
                      ),
                    ),
                  ),
                  Positioned(right: -18, top: -18, child: _bubble(70, 0.16)),
                  Positioned(left: -12, bottom: -22, child: _bubble(56, 0.12)),
                  Center(child: Icon(icon, size: 46, color: Colors.white, shadows: const [Shadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 3))])),
                  if (selected)
                    const Positioned(right: 8, top: 8, child: CircleAvatar(radius: 11, backgroundColor: Colors.white, child: Icon(Icons.check_rounded, size: 16, color: Color(0xFF2F7BFF)))),
                ]),
              ),
            ),
            SizedBox(
              height: 50,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.15)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _bubble(double s, double a) => Container(width: s, height: s, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: a)));
}

/// Rounded white panel with a light shadow, used in premium lists.
class PremiumCard extends StatelessWidget {
  const PremiumCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => AppCard(padding: padding, onTap: onTap, child: child);
}

/// Icon + title row with a chevron for premium menus.
class MenuRow extends StatelessWidget {
  const MenuRow({super.key, required this.icon, required this.color, required this.title, this.subtitle, this.onTap, this.trailing});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: color, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5)),
                if (subtitle != null)
                  Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
              ]),
            ),
            trailing ?? Icon(Icons.chevron_right_rounded, color: mutedText(context)),
          ]),
        ),
      );
}

/// Small coloured label, e.g. "C1 · Diplomacy".
class TagPill extends StatelessWidget {
  const TagPill(this.text, {super.key, this.color = const Color(0xFF2F7BFF), this.filled = true});
  final String text;
  final Color color;
  final bool filled;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: filled ? color : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: TextStyle(color: filled ? Colors.white : color, fontWeight: FontWeight.w700, fontSize: 12.5)),
      );
}

/// Rounded white dropdown with a small label, used for filters.
class PremiumDropdown<T> extends StatelessWidget {
  const PremiumDropdown({super.key, required this.label, required this.icon, required this.value, required this.items, required this.onChanged});
  final String label;
  final IconData icon;
  final T value;
  final List<(T, String, IconData)> items;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF142039) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: dark ? const Color(0xFF24324F) : const Color(0xFFE1E9F7)),
        boxShadow: [BoxShadow(color: const Color(0xFF0E2A5E).withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: mutedText(context))),
        DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            isDense: true,
            borderRadius: BorderRadius.circular(16),
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF2F7BFF)),
            items: [
              for (final (v, text, ic) in items)
                DropdownMenuItem<T>(
                  value: v,
                  child: Row(children: [
                    Icon(ic, size: 18, color: const Color(0xFF2F7BFF)),
                    const SizedBox(width: 8),
                    Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                  ]),
                ),
            ],
            onChanged: (v) => onChanged(v as T),
          ),
        ),
      ]),
    );
  }
}
