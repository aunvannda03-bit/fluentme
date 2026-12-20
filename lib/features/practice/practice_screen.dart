import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/content/english_content.dart';
import '../../data/content/practice.dart';
import '../../data/fresh.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';

class PracticeKind {
  const PracticeKind(this.id, this.lang, this.skill, this.title, this.intro, this.builtIn, {this.planKey, this.hskLevel, this.needsSearch = false});
  final String id;
  final Lang lang;
  final String skill;
  final String title;
  final String intro;
  final List<PracticeSet> builtIn;
  final String? planKey;
  final int? hskLevel;
  final bool needsSearch;

  static PracticeKind parse(String id) {
    if (id.startsWith('hsk-')) {
      final lv = int.tryParse(id.substring(4))?.clamp(1, 9) ?? 1;
      return PracticeKind(id, Lang.zh, 'reading', 'HSK 3.0 Level $lv practice',
          'Original practice questions modelled on the skills of this level. They are not official HSK questions.',
          lv == 1 ? [...chineseReadingSets, chineseGrammarSet] : const [],
          hskLevel: lv);
    }
    return switch (id) {
      'en-listening' => const PracticeKind('en-listening', Lang.en, 'listening', 'Listening',
          'Listen to the conversation (you can play it twice), then answer. The transcript appears after you check your answers.', englishListeningSets,
          planKey: 'en-listening'),
      'en-grammar' => const PracticeKind('en-grammar', Lang.en, 'grammar', 'Grammar', 'Choose the correct option to complete each sentence.', [englishGrammarSet]),
      'en-news' => const PracticeKind('en-news', Lang.en, 'reading', 'English News',
          'A summary of a real, recent news story with comprehension and vocabulary questions.', [],
          needsSearch: true),
      'zh-listening' => const PracticeKind('zh-listening', Lang.zh, 'listening', 'Chinese listening',
          'Listen to the dialogue (twice at most), then answer. The transcript appears after you check your answers.', chineseListeningSets,
          planKey: 'zh-listening'),
      'zh-reading' => const PracticeKind('zh-reading', Lang.zh, 'reading', 'Chinese reading',
          'Read the text. Change how Chinese is shown (pinyin, English) in Profile.', chineseReadingSets,
          planKey: 'zh-reading'),
      'zh-grammar' => const PracticeKind('zh-grammar', Lang.zh, 'grammar', 'Chinese grammar', 'Beginner sentence patterns.', [chineseGrammarSet]),
      _ => const PracticeKind('en-reading', Lang.en, 'reading', 'Reading',
          'An academic passage with TRUE / FALSE / NOT GIVEN and multiple-choice questions.', englishReadingSets,
          planKey: 'en-reading'),
    };
  }
}

const chineseTopics = [
  'greetings and names', 'numbers and prices', 'family members', 'food and drink', 'days and dates', 'where things are',
  'the weather', 'hobbies', 'at school', 'at the shop', 'transport', 'telling the time', 'at the restaurant', 'my home',
  'colours and clothes', 'the body and health', 'jobs', 'weekend plans',
];

/// Asks the AI tutor for a new practice set of the given kind, on a topic the
/// learner has not practised recently.
Future<PracticeSet> generatePracticeSet(WidgetRef ref, PracticeKind k, {String? topic, String? accent}) async {
  final ctrl = ref.read(appProvider.notifier);
  final d = ctrl.data;
  final st = Stats(d);
  final topicPool = 'topics.${k.id}';
  final usedTopics = d.seen[topicPool] ?? const <String>[];
  final (pick, _) = pickFresh(k.lang == Lang.zh ? chineseTopics : englishTopics, usedTopics, (t) => t);
  final chosen = topic ?? pick.first;
  final avoid = [...(d.seen['practice.${k.id}'] ?? const <String>[]), ...usedTopics].reversed.take(25).toList();
  final result = await ref.read(aiServiceProvider).run(
    AiTask.generatePractice,
    {
      'kind': k.hskLevel != null ? 'hsk' : k.id,
      'hsk_level': ?k.hskLevel,
      'en_level': d.profile.enLevel,
      'ielts_target': d.profile.ieltsTarget,
      'topic': chosen,
      'accent': accent ?? d.profile.accent,
      'avoid': avoid,
      'weak_areas': [for (final w in st.topWeak(k.lang, 3)) w.key],
    },
    validate: (j) => PracticeSet.fromAi(j, k.lang, k.skill) != null,
  );
  if (topic == null) ctrl.markSeen(topicPool, [chosen]);
  return PracticeSet.fromAi(result, k.lang, k.skill)!;
}

class PracticeScreen extends ConsumerStatefulWidget {
  const PracticeScreen({super.key, required this.kind});
  final String kind;
  @override
  ConsumerState<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends ConsumerState<PracticeScreen> {
  late final PracticeKind k = PracticeKind.parse(widget.kind);
  PracticeSet? _set;
  bool _loading = false;
  String? _error;
  int _round = 0;

  String get _pool => 'practice.${k.id}';

  @override
  void initState() {
    super.initState();
    final seen = ref.read(appProvider).data.seen[_pool] ?? const <String>[];
    final ai = ref.read(aiServiceProvider);
    if (k.builtIn.isNotEmpty) {
      final (pick, exhausted) = pickFresh(k.builtIn, seen, (s) => s.title);
      // Every built-in set done before: get a new one from the AI teacher.
      if (exhausted && ai.available) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _generate());
      } else {
        _set = pick.first;
      }
    } else if (ai.available && !k.needsSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _generate());
    }
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await generatePracticeSet(ref, k);
      if (mounted) {
        setState(() {
          _set = s;
          _round++;
        });
      }
    } on AiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _nextBuiltIn() {
    final seen = ref.read(appProvider).data.seen[_pool] ?? const <String>[];
    final (pick, _) = pickFresh([for (final s in k.builtIn) if (s.title != _set?.title) s], seen, (s) => s.title);
    if (pick.isEmpty) return;
    setState(() {
      _set = pick.first;
      _round++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    return Scaffold(
      appBar: AppBar(title: Text(k.title)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        Text(k.intro, style: TextStyle(color: mutedText(context))),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (k.builtIn.length > 1) OutlinedButton.icon(onPressed: _loading ? null : _nextBuiltIn, icon: const Icon(Icons.shuffle_rounded), label: const Text('Another built-in set')),
          if (ai.available)
            FilledButton.icon(
              onPressed: _loading ? null : _generate,
              icon: const Icon(Icons.auto_awesome_rounded),
              label: Text(k.needsSearch ? 'Get a news story' : 'New AI practice set'),
            ),
        ]),
        if (!ai.available && (k.builtIn.isEmpty || k.needsSearch)) ...[const SizedBox(height: 12), AiUnavailableCard(ai.unavailableReason ?? '')],
        if (_loading) LoadingRow(k.needsSearch ? 'Finding a recent news story…' : 'Writing your practice set…'),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: AppColors.error))),
        const SizedBox(height: 12),
        if (_set != null && !_loading)
          PracticeView(
            key: ValueKey(_round),
            set: _set!,
            onFinished: (score, max) {
              ref.read(appProvider.notifier).markSeen(_pool, [_set!.title]);
              ref.read(appProvider.notifier).completeActivity(
                    planKey: k.planKey,
                    lang: k.lang,
                    skill: k.skill,
                    label: '${k.title}: ${_set!.title}',
                    start: _startedAt,
                    score: score.toDouble(),
                    max: max.toDouble(),
                    source: ScoreSource.objective,
                  );
              showMessage(context, 'Saved to your progress.');
              _startedAt = DateTime.now();
            },
          ),
      ]),
    );
  }

  DateTime _startedAt = DateTime.now();
}

/// Shows a practice set and marks the answers. Reused by the mock test.
class PracticeView extends ConsumerStatefulWidget {
  const PracticeView({super.key, required this.set, required this.onFinished, this.maxPlays = 2, this.finishLabel = 'Check answers', this.accent});
  final PracticeSet set;
  final String? accent;
  final void Function(int score, int max) onFinished;
  final int maxPlays;
  final String finishLabel;
  @override
  ConsumerState<PracticeView> createState() => _PracticeViewState();
}

class _PracticeViewState extends ConsumerState<PracticeView> {
  late final List<int?> _answers = List.filled(widget.set.questions.length, null);
  bool _checked = false;
  int _playsLeft = 0;
  bool _playing = false;
  bool _disposed = false;

  bool get _listening => widget.set.skill == 'listening';

  late final TtsService _tts;

  @override
  void initState() {
    super.initState();
    _playsLeft = widget.maxPlays;
    _tts = ref.read(ttsProvider);
  }

  @override
  void dispose() {
    _disposed = true;
    _tts.stop();
    super.dispose();
  }

  Future<void> _play() async {
    if (_playsLeft <= 0 || _playing) return;
    setState(() {
      _playsLeft--;
      _playing = true;
    });
    final p = ref.read(appProvider).data.profile;
    final ok = await _tts.speakDialogue([for (final l in widget.set.lines) (l.speaker, l.text)], widget.set.lang,
        rate: widget.set.lang == Lang.zh ? min(p.speechRate, 0.9) : p.speechRate, accent: widget.accent ?? p.accent, cancelled: () => _disposed);
    if (!mounted) return;
    setState(() {
      _playing = false;
      if (!ok) _playsLeft++;
    });
    if (!ok) showVoiceHelp(context, widget.set.lang);
  }

  void _check() {
    if (_answers.contains(null)) {
      showMessage(context, 'Answer every question first.');
      return;
    }
    var score = 0;
    for (var i = 0; i < _answers.length; i++) {
      if (_answers[i] == widget.set.questions[i].answer) score++;
    }
    setState(() => _checked = true);
    widget.onFinished(score, _answers.length);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.set;
    final mode = ref.watch(appProvider.select((x) => x.data.profile.zhDisplay));
    final score = _checked ? List.generate(_answers.length, (i) => _answers[i] == s.questions[i].answer ? 1 : 0).fold(0, (a, b) => a + b) : 0;
    Widget transcript() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (s.lines.isNotEmpty)
            for (final l in s.lines)
              s.lang == Lang.zh
                  ? ZhLine(l, mode: mode)
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: '${l.speaker}  ', style: TextStyle(fontWeight: FontWeight.w800, color: mutedText(context))),
                        TextSpan(text: l.text),
                      ])),
                    ),
          if (s.passage != null) Text(s.passage!, style: const TextStyle(height: 1.6, fontSize: 15.5)),
        ]);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(s.title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
            PracticeLabel(s.generated ? 'AI-generated practice' : 'FluentMe practice'),
          ]),
          const SizedBox(height: 12),
          if (_listening) ...[
            Row(children: [
              FilledButton.icon(
                onPressed: _playsLeft > 0 && !_playing ? _play : null,
                icon: Icon(_playing ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded),
                label: Text(_playing ? 'Playing…' : 'Play audio'),
              ),
              const SizedBox(width: 12),
              Text('$_playsLeft ${_playsLeft == 1 ? 'play' : 'plays'} left', style: TextStyle(color: mutedText(context))),
            ]),
            if (_checked) ...[const Divider(height: 28), transcript()],
          ] else
            transcript(),
          if (s.sourceUrl != null)
            TextButton.icon(
              onPressed: () => launchUrl(Uri.parse(s.sourceUrl!), mode: LaunchMode.externalApplication),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text('Source: ${s.sourceTitle ?? s.sourceUrl}', overflow: TextOverflow.ellipsis),
            ),
        ]),
      ),
      const SizedBox(height: 12),
      for (var i = 0; i < s.questions.length; i++) _question(i),
      const SizedBox(height: 8),
      if (!_checked)
        FilledButton(onPressed: _check, child: Text(widget.finishLabel))
      else
        AppCard(
          child: Row(children: [
            Text('$score / ${s.questions.length}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
            const SizedBox(width: 12),
            const SourceBadge(ScoreSource.objective),
          ]),
        ),
    ]);
  }

  Widget _question(int i) {
    final q = widget.set.questions[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${i + 1}. ${q.prompt}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
          const SizedBox(height: 8),
          for (var j = 0; j < q.options.length; j++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _OptionTile(
                text: q.options[j],
                selected: _answers[i] == j,
                state: !_checked ? null : (j == q.answer ? true : (_answers[i] == j ? false : null)),
                onTap: _checked ? null : () => setState(() => _answers[i] = j),
              ),
            ),
          if (_checked)
            Text(
              '${_answers[i] == q.answer ? 'Correct. ' : 'Answer: ${q.options[q.answer]}. '}${q.explanation}',
              style: TextStyle(color: mutedText(context), fontSize: 13.5),
            ),
        ]),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.text, required this.selected, required this.state, required this.onTap});
  final String text;
  final bool selected;
  final bool? state; // true = correct answer, false = learner's wrong choice
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final color = state == true ? AppColors.success : (state == false ? AppColors.error : (selected ? AppColors.blue : null));
    return Material(
      color: color?.withValues(alpha: 0.1) ?? Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color ?? (isDark(context) ? const Color(0xFF2B3A5A) : const Color(0xFFDCE4F0)), width: selected || state != null ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(children: [
            Icon(
              state == true ? Icons.check_circle_rounded : (state == false ? Icons.cancel_rounded : (selected ? Icons.radio_button_checked : Icons.radio_button_off)),
              color: color ?? mutedText(context),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
          ]),
        ),
      ),
    );
  }
}
