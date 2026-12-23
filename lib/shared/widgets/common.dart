import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_config.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/practice.dart';
import '../../data/models.dart';

bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;
Color mutedText(BuildContext context) => isDark(context) ? const Color(0xFF9BA8C2) : const Color(0xFF5A6680);

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating));
}

/// Explains how to install a missing text-to-speech voice.
void showVoiceHelp(BuildContext context, Lang lang) =>
    showVoiceHelpFor(context, lang == Lang.zh ? 'Chinese (Mandarin)' : 'English (United Kingdom)');

void showVoiceHelpFor(BuildContext context, String name) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('No $name voice on this phone', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(
            'FluentMe uses your phone\'s text-to-speech voices. To hear $name:\n'
            '1. Install or update "Speech Recognition and Synthesis from Google".\n'
            '2. Open Settings → search "Text-to-speech" → set Preferred engine to Google.\n'
            '3. Tap the gear next to Google → Install voice data → $name.\n'
            'Then come back and tap the speaker again.',
            style: TextStyle(color: mutedText(context), height: 1.5),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => launchUrl(Uri.parse('https://play.google.com/store/apps/details?id=com.google.android.tts'), mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.download_rounded),
            label: const Text('Get Google speech engine'),
          ),
        ]),
      ),
    ),
  );
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color, this.gradient});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: gradient == null ? (color ?? Theme.of(context).colorScheme.surface) : null,
          gradient: gradient,
          borderRadius: BorderRadius.circular(18),
          border: color == null && gradient == null ? Border.all(color: dark ? const Color(0xFF24324F) : const Color(0xFFE3EAF5)) : null,
          boxShadow: dark ? null : [BoxShadow(color: const Color(0xFF0E2A5E).withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final String? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
        child: Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
          if (trailing != null) Text(trailing!, style: TextStyle(fontSize: 13, color: mutedText(context))),
        ]),
      );
}

/// Labels where a score came from.
class SourceBadge extends StatelessWidget {
  const SourceBadge(this.source, {super.key, this.short = false});
  final ScoreSource source;
  final bool short;
  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (source) {
      ScoreSource.objective => (short ? 'Quiz' : 'Quiz score', AppColors.objective),
      ScoreSource.aiEstimate => (short ? 'AI est.' : 'AI estimate · not official', AppColors.aiEstimate),
      ScoreSource.official => (short ? 'Official' : 'Official · entered by you', AppColors.official),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, this.size = 64, this.color = AppColors.english, this.stroke = 7, this.child});
  final double value;
  final double size;
  final Color color;
  final double stroke;
  final Widget? child;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(value.clamp(0, 1).toDouble(), color, stroke, isDark(context)),
          child: Center(child: child),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.color, this.stroke, this.dark);
  final double v;
  final Color color;
  final double stroke;
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false,
        Paint()
          ..color = dark ? const Color(0xFF26355A) : const Color(0xFFE6ECF6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke);
    canvas.drawArc(r, -math.pi / 2, math.pi * 2 * v, false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _RingPainter o) => o.v != v || o.color != color || o.dark != dark;
}

class LinearBar extends StatelessWidget {
  const LinearBar({super.key, required this.value, this.color = AppColors.english, this.height = 8, this.background});
  final double value;
  final Color color;
  final double height;
  final Color? background;
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: value.clamp(0, 1).toDouble(),
          minHeight: height,
          color: color,
          backgroundColor: background ?? (isDark(context) ? const Color(0xFF26355A) : const Color(0xFFE6ECF6)),
        ),
      );
}

/// Square pastel tile with an icon, as on the Home and Chinese Academy screens.
class SkillTile extends StatelessWidget {
  const SkillTile({super.key, required this.icon, required this.label, required this.color, this.sub, this.onTap, this.big = false});
  final IconData icon;
  final String label;
  final String? sub;
  final Color color;
  final VoidCallback? onTap;
  final bool big;
  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return Material(
      color: color.withValues(alpha: dark ? 0.2 : 0.12),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: big ? 18 : 12, horizontal: 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: big ? 48 : 40,
              height: big ? 48 : 40,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: big ? 26 : 22),
            ),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: big ? 15 : 13)),
            if (sub != null) Text(sub!, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: mutedText(context))),
          ]),
        ),
      ),
    );
  }
}

/// Row with a coloured icon and a chevron, as in "Other Learning Areas".
class AreaRow extends StatelessWidget {
  const AreaRow({super.key, required this.icon, required this.color, required this.title, this.subtitle, required this.onTap});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: subtitle == null ? null : Text(subtitle!, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
        trailing: const Icon(Icons.chevron_right),
      );
}

/// Round speaker button that reads text aloud with the device voice.
class SpeakButton extends ConsumerWidget {
  const SpeakButton(this.text, this.lang, {super.key, this.size = 40, this.filled = false, this.accent});
  final String text;
  final Lang lang;
  final String? accent;
  final double size;
  final bool filled;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rate = ref.watch(appProvider.select((s) => s.data.profile.speechRate));
    final profileAccent = ref.watch(appProvider.select((s) => s.data.profile.accent));
    return SizedBox(
      width: size,
      height: size,
      child: IconButton.filledTonal(
        style: filled ? IconButton.styleFrom(backgroundColor: AppColors.blue, foregroundColor: Colors.white) : null,
        padding: EdgeInsets.zero,
        tooltip: 'Play audio',
        onPressed: () async {
          final ok = await ref.read(ttsProvider).speak(text, lang, rate: rate, accent: accent ?? profileAccent);
          if (!ok && context.mounted) showVoiceHelp(context, lang);
        },
        icon: Icon(Icons.volume_up_rounded, size: size * 0.5),
      ),
    );
  }
}

/// A line of Chinese shown according to the learner's display setting.
class ZhLine extends StatelessWidget {
  const ZhLine(this.line, {super.key, required this.mode, this.showSpeaker = true, this.fontSize = 21});
  final DialogueLine line;
  final String mode;
  final bool showSpeaker;
  final double fontSize;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(line.text, style: TextStyle(fontSize: fontSize, height: 1.3)),
              if (mode != 'hz' && line.pinyin != null)
                Text(line.pinyin!, style: const TextStyle(color: AppColors.chinese, fontSize: 14.5)),
              if (mode == 'full' && line.english != null)
                Text(line.english!, style: TextStyle(color: mutedText(context), fontSize: 14)),
            ]),
          ),
          if (showSpeaker) SpeakButton(line.text, Lang.zh, size: 36),
        ]),
      );
}

/// Explains why an AI feature can't run, with a sign-in action if relevant.
class AiUnavailableCard extends StatelessWidget {
  const AiUnavailableCard(this.reason, {super.key});
  final String reason;
  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.amber.withValues(alpha: 0.12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline, color: AppColors.amber),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reason),
              if (AppConfig.backendConfigured)
                TextButton(onPressed: () => context.push('/sign-in'), child: const Text('Sign in')),
            ]),
          ),
        ]),
      );
}

class LoadingRow extends StatelessWidget {
  const LoadingRow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(children: [
          const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 3)),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: TextStyle(color: mutedText(context)))),
        ]),
      );
}

class PracticeLabel extends StatelessWidget {
  const PracticeLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isDark(context) ? const Color(0xFF1E2B47) : const Color(0xFFEAF0F9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: TextStyle(fontSize: 12, color: mutedText(context))),
      );
}

/// Illustrated header with back button, as on the academy screens.
class SceneHeader extends StatelessWidget {
  const SceneHeader({super.key, required this.scene, required this.title, required this.subtitle, this.height = 210, this.badge});
  final Widget scene;
  final String title;
  final String subtitle;
  final double height;
  final Widget? badge;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Stack(fit: StackFit.expand, children: [
          scene,
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x660E2A5E), Colors.transparent, Color(0xCC0E2A5E)],
                stops: [0, 0.4, 1],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 12, 0),
              child: Row(children: [
                if (Navigator.of(context).canPop())
                  IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back, color: Colors.white)),
                const Spacer(),
                ?badge,
              ]),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: 16,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800, height: 1.1)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            ]),
          ),
        ]),
      );
}

/// Simple vertical bars for weekly activity.
class WeekBars extends StatelessWidget {
  const WeekBars({super.key, required this.values, required this.labels, this.colors, this.height = 110, this.goal});
  final List<int> values;
  final List<String> labels;
  final List<Color>? colors;
  final double height;
  final int? goal;
  @override
  Widget build(BuildContext context) {
    final mx = [...values, goal ?? 1, 1].reduce(math.max).toDouble();
    const palette = [AppColors.listening, AppColors.listening, AppColors.listening, AppColors.amber, AppColors.english, AppColors.listening, AppColors.listening];
    return SizedBox(
      height: height + 22,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Tooltip(
                message: '${values[i]} min',
                child: Container(
                  height: math.max(4, height * values[i] / mx),
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: (colors ?? palette)[i % (colors ?? palette).length].withValues(alpha: values[i] == 0 ? 0.25 : 1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(labels[i], style: TextStyle(fontSize: 11, color: mutedText(context))),
            ]),
          ),
      ]),
    );
  }
}

/// Explains why the natural AI voice failed, in a clear alert (once per app
/// session unless [always]), and offers to retry or use the phone voice.
Future<void> alertVoiceProblem(BuildContext context, WidgetRef ref, {bool always = false}) async {
  final n = ref.read(naturalVoiceProvider);
  if (!always && n.alerted) return;
  n.alerted = true;
  final reason = n.lastError ?? 'unknown error';
  final r = reason.toLowerCase();
  final hint = r.contains('sign in')
      ? 'Sign in to your account; natural voices run on the FluentMe server.'
      : r.contains('429') && r.contains('limit')
          ? r.contains('today')
              ? "You've used today's AI allowance in the app. It resets tomorrow."
              : "Google's speech service limited the requests. Wait a minute and try again; if it keeps happening, check the rate limits of the Gemini API project."
          : r.contains('refused') || r.contains('billing')
              ? 'The Gemini API key was refused for speech. In Google AI Studio, check that the key is active and the project has billing turned on.'
              : r.contains('longer than') || r.contains('in time')
                  ? 'The speech service was too slow. Try again; a faster model is tried automatically.'
                  : r.contains('network')
                      ? 'Check your internet connection.'
                      : 'Try again. If it keeps failing, send this message to the developer.';
  final action = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.record_voice_over_rounded, color: AppColors.error),
      title: const Text('Natural AI voice is not working'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Reason:', style: TextStyle(fontWeight: FontWeight.w800)),
          SelectableText(reason),
          const SizedBox(height: 10),
          Text(hint),
          const SizedBox(height: 10),
          const Text('Until then, the app uses your phone voice.', style: TextStyle(fontStyle: FontStyle.italic)),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, 'device'), child: const Text('Always use phone voice')),
        TextButton(onPressed: () => Navigator.pop(d, 'retry'), child: const Text('Try again')),
        FilledButton(onPressed: () => Navigator.pop(d), child: const Text('OK')),
      ],
    ),
  );
  if (!context.mounted) return;
  final ctrl = ref.read(appProvider.notifier);
  if (action == 'device') {
    ctrl.setDraft('voice.mode', 'device');
    showMessage(context, 'Teacher voice set to the phone voice. You can change it in Profile.');
  } else if (action == 'retry') {
    final ok = await n.speak('Hello! The natural voice is working again.', male: voiceMode(ctrl.data) == 'male');
    if (!context.mounted) return;
    if (ok) {
      showMessage(context, 'The natural voice works now.');
    } else {
      await alertVoiceProblem(context, ref, always: true);
    }
  }
}
