import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_course.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../diplomacy/diplomacy_hub.dart' show QuizBlock;

const coursePool = 'zh.course';

/// Chinese from zero: five stages of lessons.
class ChineseCourseScreen extends ConsumerWidget {
  const ChineseCourseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = {...?ref.watch(appProvider).data.seen[coursePool]};
    final all = [for (final s in chineseCourse) ...s.lessons];
    final next = all.where((l) => !done.contains(l.id)).firstOrNull;
    return PremiumPage(
      title: 'Chinese from Zero',
      subtitle: '${done.where((id) => all.any((l) => l.id == id)).length} of ${all.length} lessons complete',
      children: [
        if (next != null)
          AppCard(
            gradient: const LinearGradient(colors: [Color(0xFFF26B3A), Color(0xFFD93A2B)]),
            onTap: () => context.push('/chinese/lesson/${next.id}'),
            child: Row(children: [
              const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Continue', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                  Text(next.title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('${next.minutes} min · ${next.summary}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 6),
        for (final s in chineseCourse) _StageCard(stage: s, done: done),
        const SizedBox(height: 8),
        Text('Audio uses your phone\'s Mandarin text-to-speech voice, not recordings of native speakers.',
            style: TextStyle(fontSize: 12, color: mutedText(context))),
      ],
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({required this.stage, required this.done});
  final CourseStage stage;
  final Set<String> done;

  @override
  Widget build(BuildContext context) {
    final n = stage.lessons.where((l) => done.contains(l.id)).length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: n == stage.lessons.length
                    ? const LinearGradient(colors: [Color(0xFF34C46E), Color(0xFF1F9D57)])
                    : const LinearGradient(colors: [Color(0xFFF26B3A), Color(0xFFD93A2B)]),
              ),
              child: Center(
                child: n == stage.lessons.length
                    ? const Icon(Icons.check_rounded, color: Colors.white)
                    : Text('${stage.number}', style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Stage ${stage.number}: ${stage.title}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text('${stage.level} · $n/${stage.lessons.length} lessons', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          LinearBar(value: n / stage.lessons.length, color: AppColors.chinese, height: 6),
          const SizedBox(height: 6),
          for (final l in stage.lessons)
            MenuRow(
              icon: done.contains(l.id) ? Icons.check_circle_rounded : Icons.play_circle_outline_rounded,
              color: done.contains(l.id) ? AppColors.success : AppColors.chinese,
              title: l.title,
              subtitle: '${l.minutes} min · ${l.summary}',
              onTap: () => context.push('/chinese/lesson/${l.id}'),
            ),
        ]),
      ),
    );
  }
}

/// One lesson: explanations, word tables with audio, dialogues with repeat,
/// links to practice and a short quiz.
class CourseLessonScreen extends ConsumerStatefulWidget {
  const CourseLessonScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<CourseLessonScreen> createState() => _CourseLessonScreenState();
}

class _CourseLessonScreenState extends ConsumerState<CourseLessonScreen> {
  final _start = DateTime.now();
  late final AppController _ctrl;
  late final SpeechService _speech;
  String? _listeningKey;
  final Map<String, String> _heard = {};
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _speech = ref.read(speechProvider);
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  Future<void> _say(String t) async {
    final ok = await ref.read(ttsProvider).speak(t, Lang.zh, rate: min(_ctrl.data.profile.speechRate, 0.9));
    if (!ok && mounted) showVoiceHelp(context, Lang.zh);
  }

  /// Share of the target's characters that speech recognition heard.
  static int _match(String target, String heard) {
    final t = target.replaceAll(RegExp(r'[^\u4e00-\u9fff]'), '').split('');
    if (t.isEmpty) return 0;
    final h = heard.split('').toSet();
    return (100 * t.where(h.contains).length / t.length).round();
  }

  Future<void> _repeat(String key, String target) async {
    if (_listeningKey == key) {
      final text = await _speech.stop();
      setState(() {
        _listeningKey = null;
        _heard[key] = text;
      });
      return;
    }
    if (_listeningKey != null) await _speech.stop();
    final ok = await _speech.start(Lang.zh, (t) {
      if (mounted) setState(() => _heard[key] = t);
    });
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available. Install Google speech services with Chinese.');
      return;
    }
    setState(() {
      _listeningKey = key;
      _heard[key] = '';
    });
  }

  void _complete(CourseLesson l) {
    if (_completed) return;
    _completed = true;
    _ctrl.markSeen(coursePool, [l.id]);
    _ctrl.completeActivity(planKey: 'zh-pinyin', lang: Lang.zh, skill: 'vocabulary', label: 'Chinese course · ${l.title}', start: _start);
    showMessage(context, 'Lesson complete. 很好！');
  }

  @override
  Widget build(BuildContext context) {
    final l = lessonById(widget.id);
    if (l == null) return const PremiumPage(title: 'Lesson', children: [Text('This lesson was not found.')]);
    final stage = chineseCourse.firstWhere((s) => s.lessons.contains(l));
    final i = stage.lessons.indexOf(l);
    final nextLesson = i + 1 < stage.lessons.length
        ? stage.lessons[i + 1]
        : (stage.number < chineseCourse.length ? chineseCourse[stage.number].lessons.first : null);
    final done = ref.watch(appProvider.select((s) => s.data.seen[coursePool]?.contains(l.id) ?? false));
    final words = [for (final b in l.blocks) if (b.kind == BlockKind.items) ...b.items.where((it) => it.hanzi.length <= 6 && !it.hanzi.contains('…'))];

    return PremiumPage(
      title: l.title,
      subtitle: 'Stage ${stage.number} · Lesson ${i + 1} of ${stage.lessons.length}',
      children: [
        for (final (bi, b) in l.blocks.indexed) Padding(padding: const EdgeInsets.only(bottom: 14), child: _block(b, bi)),
        if (words.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () {
              var added = 0;
              for (final w in words) {
                if (_ctrl.addCustomWord(Lang.zh, CustomWord(word: w.hanzi, meaning: w.meaning, pinyin: w.pinyin))) added++;
              }
              showMessage(context, added == 0 ? 'These words are already in your flashcards.' : 'Added $added words to your Chinese flashcards.');
            },
            icon: const Icon(Icons.style_rounded),
            label: Text('Add these ${words.length} words to flashcards'),
          ),
        const SizedBox(height: 10),
        GradientButton(
          label: done ? 'Completed ✓' : 'Mark lesson complete',
          icon: Icons.check_rounded,
          onPressed: done ? null : () => _complete(l),
        ),
        if (nextLesson != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => context.pushReplacement('/chinese/lesson/${nextLesson.id}'),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: Text('Next: ${nextLesson.title}'),
          ),
        ],
      ],
    );
  }

  Widget _block(CourseBlock b, int bi) {
    final muted = mutedText(context);
    Widget head(String t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)));
    Widget intro() => b.text.isEmpty ? const SizedBox.shrink() : Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(b.text, style: TextStyle(color: muted, height: 1.4)));
    switch (b.kind) {
      case BlockKind.text:
        return AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [head(b.title), Text(b.text, style: const TextStyle(height: 1.5))]));
      case BlockKind.rules:
        return AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            head(b.title),
            intro(),
            for (final (rule, ex) in b.rules)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.circle, size: 8, color: AppColors.chinese)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(rule, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(ex, style: TextStyle(color: muted, fontSize: 14.5)),
                    ]),
                  ),
                  if (RegExp(r'[\u4e00-\u9fff]').hasMatch(ex))
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.volume_up_rounded, color: AppColors.chinese),
                      onPressed: () => _say(ex.replaceAll(RegExp(r'[^\u4e00-\u9fff，。？！、]'), ' ')),
                    ),
                ]),
              ),
          ]),
        );
      case BlockKind.items:
        return AppCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 8, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            head(b.title),
            intro(),
            for (final it in b.items)
              InkWell(
                onTap: () => _say(it.hanzi.replaceAll('…', '')),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 52),
                      child: Text(it.hanzi, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(it.pinyin, style: const TextStyle(color: AppColors.chinese, fontWeight: FontWeight.w700)),
                        Text(it.meaning),
                        if (it.note.isNotEmpty) Text(it.note, style: TextStyle(fontSize: 12.5, color: muted)),
                      ]),
                    ),
                    if (it.hanzi.length == 1 && RegExp(r'[\u4e00-\u9fff]').hasMatch(it.hanzi))
                      IconButton(
                        tooltip: 'Write it',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.brush_rounded, color: muted, size: 20),
                        onPressed: () => context.push('/chinese/characters?c=${Uri.encodeComponent(it.hanzi)}'),
                      ),
                    const Icon(Icons.volume_up_rounded, color: AppColors.chinese),
                    const SizedBox(width: 6),
                  ]),
                ),
              ),
          ]),
        );
      case BlockKind.dialogue:
        return AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: head(b.title)),
              TextButton.icon(onPressed: () => _say(b.lines.map((x) => x.hanzi).join(' ')), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Play all')),
            ]),
            intro(),
            for (final (li, line) in b.lines.indexed) _line(line, 'b$bi-$li'),
          ]),
        );
      case BlockKind.link:
        return AppCard(
          onTap: () => context.push(b.route),
          child: Row(children: [
            const Icon(Icons.open_in_new_rounded, color: AppColors.chinese),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(b.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                if (b.text.isNotEmpty) Text(b.text, style: TextStyle(fontSize: 12.5, color: muted)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded),
          ]),
        );
      case BlockKind.quiz:
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          head(b.title),
          QuizBlock(
            questions: [for (final q in b.quiz) q.toMap()],
            onFinished: (s, m) {
              final l = lessonById(widget.id)!;
              _ctrl.completeActivity(lang: Lang.zh, skill: 'reading', label: 'Chinese course quiz · ${l.title}', start: _start, score: s.toDouble(), max: m.toDouble(), source: ScoreSource.objective);
              if (s * 2 >= m) _complete(l);
            },
          ),
        ]);
    }
  }

  Widget _line(DLine line, String key) {
    final heard = _heard[key];
    final listening = _listeningKey == key;
    final pct = heard == null || heard.isEmpty ? null : _match(line.hanzi, heard);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: (line.speaker == 'A' || line.speaker == 'Q' ? AppColors.chinese : AppColors.blue).withValues(alpha: 0.15),
          child: Text(line.speaker, style: TextStyle(fontWeight: FontWeight.w800, color: line.speaker == 'A' || line.speaker == 'Q' ? AppColors.chinese : AppColors.blue)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(line.hanzi, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
            Text(line.pinyin, style: const TextStyle(color: AppColors.chinese)),
            Text(line.english, style: TextStyle(fontSize: 13, color: mutedText(context))),
            if (heard != null && (heard.isNotEmpty || listening))
              Text(
                listening ? 'Heard: $heard' : 'Heard: $heard · ${pct ?? 0}% of characters recognised',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: (pct ?? 0) >= 80 ? AppColors.success : AppColors.amber),
              ),
          ]),
        ),
        IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.volume_up_rounded, color: AppColors.chinese), onPressed: () => _say(line.hanzi)),
        IconButton(
          visualDensity: VisualDensity.compact,
          icon: Icon(listening ? Icons.stop_circle_rounded : Icons.mic_rounded, color: listening ? AppColors.error : AppColors.blue),
          onPressed: () => _repeat(key, line.hanzi),
        ),
      ]),
    );
  }
}
