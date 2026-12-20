import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/diplomacy_content.dart';
import '../../data/content/fluency_content.dart';
import '../../data/fresh.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import 'diplomacy_hub.dart';

// ---------------------------------------------------------------------------
// Geopolitics & International Affairs Research Lab

class ResearchLabScreen extends ConsumerStatefulWidget {
  const ResearchLabScreen({super.key});
  @override
  ConsumerState<ResearchLabScreen> createState() => _ResearchLabScreenState();
}

class _ResearchLabScreenState extends ConsumerState<ResearchLabScreen> {
  String _level = 'B2';
  String? _topic;
  bool _paste = false;
  bool _fromArticle = false;
  final _article = TextEditingController();
  Map<String, dynamic>? _r;
  String? _shownTopic;
  bool _busy = false;
  bool _scored = false;
  final _start = DateTime.now();

  @override
  void initState() {
    super.initState();
    final seen = ref.read(appProvider).data.seen['lab.topics'] ?? const [];
    _topic = pickFresh(labTopics, seen, (t) => t.$1).$1.first.$1;
  }

  @override
  void dispose() {
    _article.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final pasted = _paste ? _article.text.trim() : '';
    if (_paste && pasted.length < 3) {
      showMessage(context, 'Type a topic or paste an article first.');
      return;
    }
    // Short text is treated as your own topic; longer text as an article.
    final ownTopic = _paste && pasted.length < 400;
    setState(() {
      _busy = true;
      _r = null;
      _scored = false;
    });
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.researchArticle,
        {
          'topic': ownTopic ? pasted : (_paste ? 'the pasted article' : _topic),
          'cefr': _level,
          if (_paste && !ownTopic) 'article': pasted.length > 6000 ? pasted.substring(0, 6000) : pasted,
        },
        validate: (j) => j['sections'] is List && (j['sections'] as List).isNotEmpty && cleanQuestions(j['questions']).length >= 3,
      );
      if (!mounted) return;
      setState(() {
        _r = r;
        _shownTopic = ownTopic ? pasted : (_paste ? '${r['title'] ?? 'Your article'}' : _topic);
        _fromArticle = _paste && !ownTopic;
      });
      if (!_paste && _topic != null) ref.read(appProvider.notifier).markSeen('lab.topics', [_topic!]);
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final r = _r;
    return PremiumPage(
      title: 'Research Lab',
      subtitle: 'Geopolitics & International Affairs',
      children: [
        if (!ai.available) ...[AiUnavailableCard(ai.unavailableReason ?? ''), const SizedBox(height: 12)],
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: ChoiceChip(label: const Text('Choose a topic'), selected: !_paste, onSelected: (_) => setState(() => _paste = false))),
              const SizedBox(width: 8),
              Expanded(child: ChoiceChip(label: const Text('My topic or article'), selected: _paste, onSelected: (_) => setState(() => _paste = true))),
            ]),
            const SizedBox(height: 12),
            if (!_paste)
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final (t, c) in labTopics)
                  ChoiceChip(avatar: Icon(c.icon, size: 16), label: Text(t), selected: _topic == t, onSelected: (_) => setState(() => _topic = t)),
              ])
            else ...[
              TextField(
                controller: _article,
                minLines: 5,
                maxLines: 10,
                decoration: const InputDecoration(hintText: 'Type your own topic (short), or paste an article from a source you trust (long).'),
              ),
              const SizedBox(height: 6),
              Text('A short entry is used as your topic: the AI writes a balanced background explainer. A long entry is treated as an article: the lab works only from that text. Facts, analysis and disputed claims are kept separate.',
                  style: TextStyle(fontSize: 12, color: mutedText(context))),
            ],
            const SizedBox(height: 12),
            const Text('Reading level', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'B1', label: Text('B1')),
                ButtonSegment(value: 'B2', label: Text('B2')),
                ButtonSegment(value: 'C1', label: Text('C1')),
                ButtonSegment(value: 'C2', label: Text('C2')),
              ],
              selected: {_level},
              onSelectionChanged: (s) => setState(() => _level = s.first),
            ),
            const SizedBox(height: 14),
            GradientButton(label: _busy ? 'Preparing…' : 'Build my reading', icon: Icons.auto_awesome_rounded, onPressed: !ai.available || _busy ? null : _generate),
          ]),
        ),
        if (_busy) const LoadingRow('Writing a balanced explainer at your level…'),
        if (r != null) ..._articleView(r),
      ],
    );
  }

  List<Widget> _articleView(Map<String, dynamic> r) {
    final sections = [for (final s in r['sections'] as List) if (s is Map) s];
    final actors = [for (final a in (r['actors'] as List? ?? const [])) if (a is Map) a];
    final views = [for (final v in (r['viewpoints'] as List? ?? const [])) if (v is Map) v];
    final vocab = [for (final v in (r['vocabulary'] as List? ?? const [])) if (v is Map) v];
    final topic = _shownTopic ?? 'this issue';
    (String, Color) kind(Object? k) => switch ('$k') {
          'fact' => ('Reported fact', AppColors.objective),
          'disputed' => ('Disputed claim', AppColors.error),
          _ => ('Analysis', AppColors.aiEstimate),
        };
    return [
      const SizedBox(height: 16),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${r['title'] ?? topic}', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            TagPill('CEFR $_level', filled: false),
            TagPill(_fromArticle ? 'Based on your pasted article' : 'AI-written explainer · not a news report', color: AppColors.aiEstimate, filled: false),
          ]),
          if (!_fromArticle) ...[
            const SizedBox(height: 6),
            Text('${r['as_of_note'] ?? 'Background knowledge may be out of date. For recent events, paste an article from a source you trust.'}',
                style: TextStyle(fontSize: 12, color: mutedText(context))),
          ],
          if (r['summary'] is String) ...[const SizedBox(height: 10), Text(r['summary'] as String, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4))],
          for (final s in sections) ...[
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('${s['heading'] ?? ''}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              TagPill(kind(s['kind']).$1, color: kind(s['kind']).$2, filled: false),
            ]),
            const SizedBox(height: 4),
            Text('${s['text'] ?? ''}', style: const TextStyle(height: 1.5)),
          ],
        ]),
      ),
      if (actors.isNotEmpty) ...[
        const SectionTitle('Key actors'),
        AppCard(
          child: Column(children: [
            for (final a in actors)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.flag_rounded, size: 18, color: AppColors.blue),
                  const SizedBox(width: 8),
                  Expanded(child: Text.rich(TextSpan(children: [TextSpan(text: '${a['name']}: ', style: const TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: '${a['position'] ?? ''}')]))),
                ]),
              ),
          ]),
        ),
      ],
      if (views.isNotEmpty) ...[
        const SectionTitle('Competing viewpoints'),
        for (final v in views)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${v['holder'] ?? 'One view'}', style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('${v['view'] ?? ''}', style: const TextStyle(height: 1.4)),
              ]),
            ),
          ),
      ],
      if (vocab.isNotEmpty) ...[
        const SectionTitle('Technical vocabulary'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(children: [
            for (final v in vocab)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${v['term']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${v['meaning'] ?? ''}${v['khmer'] is String ? '\n${v['khmer']}' : ''}'),
                isThreeLine: v['khmer'] is String,
                trailing: IconButton(
                  tooltip: 'Add to flashcards',
                  icon: const Icon(Icons.bookmark_add_rounded),
                  onPressed: () {
                    final ok = ref.read(appProvider.notifier).addCustomWord(Lang.en, CustomWord(word: '${v['term']}', meaning: '${v['meaning'] ?? ''}'));
                    showMessage(context, ok ? 'Added to your English flashcards.' : 'Already in your flashcards.');
                  },
                ),
              ),
          ]),
        ),
      ],
      const SectionTitle('Comprehension questions'),
      QuizBlock(
        questions: cleanQuestions(r['questions']),
        onFinished: (s, m) {
          if (_scored) return;
          _scored = true;
          ref.read(appProvider.notifier).completeActivity(
                planKey: 'en-dip-lab',
                lang: Lang.en,
                skill: 'reading',
                label: '$dipLabel · Research · $topic',
                start: _start,
                score: s.toDouble(),
                max: m.toDouble(),
                source: ScoreSource.objective,
              );
        },
      ),
      const SectionTitle('Take it further'),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context.push(
              '/fluency/session',
              extra: FluencyConfig(
                topicId: 'geopolitics',
                mode: FluencyMode.conversation,
                teacher: 'professional',
                level: 'advanced',
                accent: ref.read(appProvider).data.profile.accent,
                scenario: 'Debate about: $topic. Ask the learner for their position, then politely argue a different credible viewpoint, ask for evidence and keep facts separate from opinions.',
              ),
            ),
            icon: const Icon(Icons.forum_rounded),
            label: const Text('Debate with AI'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: () => context.push('/diplomacy/writing?kind=brief&prompt=${Uri.encodeComponent('Write a short policy analysis on: $topic. Set out the issue, the main viewpoints and your recommendation.')}'),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Write analysis'),
          ),
        ),
      ]),
    ];
  }
}

// ---------------------------------------------------------------------------
// Diplomatic Writing & Policy Briefs

class PolicyWritingScreen extends ConsumerStatefulWidget {
  const PolicyWritingScreen({super.key, this.kind, this.prompt});
  final String? kind;
  final String? prompt;
  @override
  ConsumerState<PolicyWritingScreen> createState() => _PolicyWritingScreenState();
}

class _PolicyWritingScreenState extends ConsumerState<PolicyWritingScreen> {
  late String _kind;
  late String _prompt;
  final _text = TextEditingController();
  Map<String, dynamic>? _r;
  bool _busy = false;
  final _start = DateTime.now();
  late final AppController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _kind = briefKinds.any((k) => k.$1 == widget.kind) ? widget.kind! : 'brief';
    _prompt = widget.prompt ?? _freshPrompt();
    _text.text = _ctrl.data.drafts['dip.writing'] ?? '';
  }

  String _freshPrompt() {
    final seen = _ctrl.data.seen['dip.prompts'] ?? const [];
    return pickFresh(briefPrompts[_kind]!, seen, textId).$1.first;
  }

  @override
  void dispose() {
    final text = _text.text, ctrl = _ctrl;
    Future.microtask(() => ctrl.setDraft('dip.writing', text));
    _text.dispose();
    super.dispose();
  }

  int get _words => RegExp(r"[A-Za-z0-9'’-]+").allMatches(_text.text).length;

  Future<void> _assess() async {
    setState(() {
      _busy = true;
      _r = null;
    });
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.assessBrief,
        {'kind': _kind, 'prompt': _prompt, 'text': _text.text.trim(), 'word_count': _words},
        validate: (j) => j['criteria'] is List && (j['criteria'] as List).length >= 4,
      );
      if (!mounted) return;
      setState(() => _r = r);
      _ctrl.markSeen('dip.prompts', [textId(_prompt)]);
      _ctrl.addCorrections(Lang.en, [for (final c in (r['corrections'] as List? ?? const [])) ?Correction.fromAi(c, from: 'Policy writing')].take(6).toList());
      _ctrl.completeActivity(planKey: 'en-dip-writing', lang: Lang.en, skill: 'writing', label: '$dipLabel · Writing · ${briefKinds.firstWhere((k) => k.$1 == _kind).$2}', start: _start);
      _ctrl.setDraft('dip.writing', null);
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final kind = briefKinds.firstWhere((k) => k.$1 == _kind);
    final r = _r;
    return PremiumPage(
      title: 'Diplomatic Writing',
      subtitle: 'Policy briefs, statements, letters and summaries',
      children: [
        SizedBox(
          height: 42,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final (id, label, _) in briefKinds)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _kind == id,
                  onSelected: (_) => setState(() {
                    _kind = id;
                    _prompt = _freshPrompt();
                    _r = null;
                  }),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(kind.$2, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
              TextButton.icon(
                onPressed: () => setState(() {
                  _ctrl.markSeen('dip.prompts', [textId(_prompt)]);
                  _prompt = _freshPrompt();
                }),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('New task'),
              ),
            ]),
            Text(_prompt, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 6),
            Text(kind.$3, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: const Text('Structure and template', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.blue)),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (part, how) in briefStructure[_kind] ?? const <(String, String)>[])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: '$part: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                        TextSpan(text: how),
                      ])),
                    ),
                  TextButton.icon(
                    onPressed: () => context.push('/library'),
                    icon: const Icon(Icons.local_library_rounded, size: 18),
                    label: const Text('See real examples in Library Resources'),
                  ),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _text,
          onChanged: (_) => setState(() {}),
          minLines: 10,
          maxLines: 24,
          decoration: const InputDecoration(hintText: 'Write here in formal British English…'),
        ),
        const SizedBox(height: 6),
        Text('$_words words', textAlign: TextAlign.right, style: TextStyle(color: mutedText(context))),
        const SizedBox(height: 8),
        if (!ai.available)
          AiUnavailableCard(ai.unavailableReason ?? '')
        else
          GradientButton(label: _busy ? 'Assessing…' : 'Get feedback', icon: Icons.fact_check_rounded, onPressed: _busy || _words < 60 ? null : _assess),
        if (_words < 60 && ai.available)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text('Write at least 60 words for feedback.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: mutedText(context)))),
        if (_busy) const LoadingRow('Your Policy Writing Coach is reading…'),
        if (r != null) ...[
          const SectionTitle('Feedback'),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('Estimated level: ${r['cefr_estimate'] ?? '—'}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const Spacer(),
                const SourceBadge(ScoreSource.aiEstimate, short: true),
              ]),
              const SizedBox(height: 10),
              for (final c in r['criteria'] as List)
                if (c is Map)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                        Text('${c['rating'] ?? '—'}/5', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.blue)),
                      ]),
                      LinearBar(value: ((c['rating'] as num?) ?? 0) / 5, color: AppColors.blue, height: 6),
                      const SizedBox(height: 3),
                      Text('${c['comment'] ?? ''}', style: TextStyle(fontSize: 13.5, color: mutedText(context), height: 1.35)),
                    ]),
                  ),
            ]),
          ),
          if (r['corrections'] is List && (r['corrections'] as List).isNotEmpty) ...[
            const SectionTitle('Corrections'),
            for (final c in r['corrections'] as List)
              if (c is Map)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${c['original']}', style: const TextStyle(decoration: TextDecoration.lineThrough, color: AppColors.error)),
                      Text('${c['corrected']}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('${c['explanation'] ?? ''}', style: TextStyle(fontSize: 13, color: mutedText(context))),
                    ]),
                  ),
                ),
          ],
          if (r['improved_version'] is String) ...[
            const SectionTitle('Improved version'),
            AppCard(child: SelectableText(r['improved_version'] as String, style: const TextStyle(height: 1.5))),
          ],
          if (r['next_steps'] is List) ...[
            const SectionTitle('Next steps'),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final s in r['next_steps'] as List)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('•  $s')),
              ]),
            ),
          ],
          const SizedBox(height: 8),
          Text('AI feedback is guidance for practice and is not an official assessment.', style: TextStyle(fontSize: 12, color: mutedText(context))),
        ],
      ],
    );
  }
}
