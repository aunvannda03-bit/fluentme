import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/backend.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/foundations_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../diplomacy/diplomacy_hub.dart' show QuizBlock, cleanQuestions;

// English Foundations: grammar, phrasal verbs and idioms, sentence building,
// vocabulary and professional writing.

const _found = 'English Foundations';

/// Texts recently shown in an area, sent to AI so it does not repeat them.
List<String> _recent(AppData d, String key) {
  try {
    return [for (final x in (jsonDecode(d.drafts['found.$key'] ?? '[]') as List)) '$x'];
  } catch (_) {
    return const [];
  }
}

void _remember(AppController c, String key, Iterable<String> texts) {
  final all = [..._recent(c.data, key), ...texts];
  c.setDraft('found.$key', jsonEncode(all.length > 150 ? all.sublist(all.length - 150) : all));
}

class FoundationsHubScreen extends StatelessWidget {
  const FoundationsHubScreen({super.key});
  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.account_tree_rounded, AppColors.english, 'Grammar Structures', 'All 12 tenses, parts of speech, sentence types, passive, reported speech, conditionals, relative clauses, articles and prepositions', '/foundations/grammar'),
      (Icons.forum_rounded, AppColors.writing, 'Phrasal Verbs & Idioms', 'Common phrasal verbs, professional and diplomatic idioms, practice and a daily challenge', '/foundations/phrasal'),
      (Icons.construction_rounded, AppColors.listening, 'Sentence Builder', 'Arrange words, Khmer to English, simple to complex, with AI correction', '/foundations/sentences'),
      (Icons.spellcheck_rounded, AppColors.amber, 'Vocabulary Master', 'Synonyms and antonyms, word families, academic words, collocations, topics and Library words', '/foundations/vocab'),
      (Icons.edit_document, AppColors.chinese, 'Professional Writing', 'Emails, official letters, reports, minutes and diplomatic correspondence with AI review', '/foundations/writing'),
    ];
    return PremiumPage(
      title: _found,
      subtitle: 'The building blocks of fluent, accurate English',
      children: [
        for (final (icon, color, title, sub, route) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PremiumCard(child: MenuRow(icon: icon, color: color, title: title, subtitle: sub, onTap: () => context.push(route))),
          ),
      ],
    );
  }
}

// ===========================================================================
// Shared quiz: built-in questions first, then AI-written ones.

class FoundationQuiz {
  const FoundationQuiz({required this.area, required this.topic, required this.title, this.local = const []});
  final String area, topic, title;
  final List<Map<String, dynamic>> local;
}

class FoundationQuizScreen extends ConsumerStatefulWidget {
  const FoundationQuizScreen({super.key, required this.quiz});
  final FoundationQuiz quiz;
  @override
  ConsumerState<FoundationQuizScreen> createState() => _FoundationQuizScreenState();
}

class _FoundationQuizScreenState extends ConsumerState<FoundationQuizScreen> {
  List<Map<String, dynamic>>? _qs;
  String? _error;
  int _count = 10;
  int _round = 0;
  final _start = DateTime.now();

  String get _key => 'quiz.${widget.quiz.area}.${widget.quiz.topic}';

  Future<void> _load() async {
    setState(() {
      _qs = null;
      _error = null;
      _round++;
    });
    final ctrl = ref.read(appProvider.notifier);
    final seen = _recent(ctrl.data, _key).toSet();
    final local = [for (final q in widget.quiz.local) if (!seen.contains(q['q'])) q]..shuffle();
    var qs = local.take(_count).toList();
    final ai = ref.read(aiServiceProvider);
    if (qs.length < _count && ai.available) {
      try {
        final r = await ai.run(AiTask.foundationQuiz, {
          'area': widget.quiz.area,
          'topic': widget.quiz.topic,
          'count': min(25, _count - qs.length),
          'en_level': ctrl.data.profile.enLevel,
          'avoid': _recent(ctrl.data, _key).reversed.take(50).toList(),
        }, validate: (j) => cleanQuestions(j['questions']).isNotEmpty);
        qs = [...qs, ...cleanQuestions(r['questions']).where((q) => !seen.contains(q['q']))];
      } on AiException catch (e) {
        _error = e.message;
      }
    }
    if (qs.length < _count) {
      // Without AI: fill with built-in questions seen least recently.
      final rest = [for (final q in widget.quiz.local) if (!qs.contains(q)) q]..shuffle();
      qs = [...qs, ...rest].take(_count).toList();
    }
    if (!mounted) return;
    _remember(ctrl, _key, [for (final q in qs) '${q['q']}']);
    setState(() => _qs = qs);
  }

  @override
  Widget build(BuildContext context) {
    final qs = _qs;
    return PremiumPage(
      title: widget.quiz.title,
      subtitle: 'Practice · questions do not repeat',
      children: [
        if (_round == 0) ...[
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('How many questions?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final n in const [5, 10, 20]) ChoiceChip(label: Text('$n'), selected: _count == n, onSelected: (_) => setState(() => _count = n)),
              ]),
              const SizedBox(height: 6),
              Text('AI writes new questions when the built-in ones run out. AI can make mistakes.', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
            ]),
          ),
          const SizedBox(height: 12),
          GradientButton(label: 'Start', icon: Icons.play_arrow_rounded, onPressed: _load),
        ] else if (qs == null)
          const LoadingRow('Preparing your questions…')
        else ...[
          if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_error!, style: const TextStyle(color: AppColors.error))),
          if (qs.isEmpty)
            const Text('No questions available. Check your connection and try again.')
          else
            QuizBlock(
              key: ValueKey(_round),
              questions: qs,
              onFinished: (score, max) => ref.read(appProvider.notifier).completeActivity(
                    lang: Lang.en,
                    skill: widget.quiz.area == 'grammar' ? 'grammar' : 'vocabulary',
                    label: '$_found · ${widget.quiz.title}',
                    start: _start,
                    score: score.toDouble(),
                    max: max.toDouble(),
                    source: ScoreSource.objective,
                  ),
            ),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh_rounded), label: const Text('New questions')),
        ],
      ],
    );
  }
}

// ===========================================================================
// 1. Grammar Structures

class GrammarStructuresScreen extends StatelessWidget {
  const GrammarStructuresScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final groups = <String, List<GrammarNote>>{};
    for (final n in grammarNotes) {
      (groups[n.group] ??= []).add(n);
    }
    return PremiumPage(
      title: 'Grammar Structures',
      subtitle: 'Rules, examples and practice',
      children: [
        for (final g in groups.entries) ...[
          SectionTitle(g.key),
          PremiumCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(children: [
              for (final n in g.value)
                MenuRow(icon: Icons.menu_book_rounded, color: AppColors.english, title: n.title, onTap: () => context.push('/foundations/grammar/${n.id}')),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        GradientButton(
          label: 'Mixed grammar practice',
          icon: Icons.quiz_rounded,
          onPressed: () => context.push('/foundations/quiz', extra: const FoundationQuiz(area: 'grammar', topic: 'all 12 tenses and key structures (mixed)', title: 'Mixed grammar')),
        ),
      ],
    );
  }
}

class GrammarNoteScreen extends StatelessWidget {
  const GrammarNoteScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context) {
    final n = grammarNotes.firstWhere((x) => x.id == id, orElse: () => grammarNotes.first);
    return PremiumPage(
      title: n.title,
      subtitle: n.group,
      bottom: GradientButton(
        label: 'Practise ${n.title.toLowerCase()}',
        icon: Icons.quiz_rounded,
        onPressed: () => context.push('/foundations/quiz', extra: FoundationQuiz(area: 'grammar', topic: n.title, title: n.title)),
      ),
      children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final p in n.points)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 6), child: Icon(Icons.circle, size: 7, color: AppColors.english)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(p, style: const TextStyle(fontSize: 15.5, height: 1.45))),
                ]),
              ),
          ]),
        ),
        const SectionTitle('Examples'),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final e in n.examples)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text(e, style: const TextStyle(fontSize: 15.5, height: 1.4, fontStyle: FontStyle.italic))),
                  SpeakButton(e, Lang.en, size: 34),
                ]),
              ),
          ]),
        ),
      ],
    );
  }
}

// ===========================================================================
// 2. Phrasal Verbs & Idioms

List<Map<String, dynamic>> expressionQuestions(List<Expression> list) {
  final r = Random();
  final out = <Map<String, dynamic>>[];
  for (final e in list) {
    final wrong = ([...list]..remove(e)..shuffle(r)).take(3).map((x) => x.meaning).toList();
    final opts = [e.meaning, ...wrong]..shuffle(r);
    out.add({'q': 'What does "${e.text}" mean? — ${e.example}', 'options': opts, 'answer': opts.indexOf(e.meaning), 'explanation': '${e.text}: ${e.meaning}.'});
    final w2 = ([...list]..remove(e)..shuffle(r)).take(3).map((x) => x.text).toList();
    final o2 = [e.text, ...w2]..shuffle(r);
    out.add({'q': 'Which expression means "${e.meaning}"?', 'options': o2, 'answer': o2.indexOf(e.text), 'explanation': 'Example: ${e.example}'});
  }
  return out;
}

class PhrasalIdiomsScreen extends ConsumerStatefulWidget {
  const PhrasalIdiomsScreen({super.key});
  @override
  ConsumerState<PhrasalIdiomsScreen> createState() => _PhrasalIdiomsScreenState();
}

class _PhrasalIdiomsScreenState extends ConsumerState<PhrasalIdiomsScreen> {
  int _tab = 0;
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final list = _tab == 0 ? phrasalVerbs : idioms;
    final shown = [for (final e in list) if (_q.isEmpty || '${e.text} ${e.meaning}'.toLowerCase().contains(_q)) e];
    final now = DateTime.now();
    final day = now.difference(DateTime(2026)).inDays;
    final all = [...phrasalVerbs, ...idioms];
    final daily = [for (var i = 0; i < 5; i++) all[(day * 5 + i) % all.length]];
    return PremiumPage(
      title: 'Phrasal Verbs & Idioms',
      subtitle: '${phrasalVerbs.length} phrasal verbs · ${idioms.length} professional idioms',
      children: [
        PremiumCard(
          onTap: () => context.push('/foundations/quiz',
              extra: FoundationQuiz(area: _tab == 0 ? 'phrasal' : 'idioms', topic: 'today\'s challenge', title: 'Daily challenge', local: expressionQuestions(daily))),
          child: Row(children: [
            const Text('🔥', style: TextStyle(fontSize: 30)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Today's challenge", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(daily.map((e) => e.text).join(' · '), style: TextStyle(color: mutedText(context), fontSize: 13)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ),
        const SizedBox(height: 12),
        SegmentedButton<int>(
          segments: const [ButtonSegment(value: 0, label: Text('Phrasal verbs')), ButtonSegment(value: 1, label: Text('Idioms'))],
          selected: {_tab},
          onSelectionChanged: (v) => setState(() => _tab = v.first),
        ),
        const SizedBox(height: 10),
        TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded), hintText: 'Search', isDense: true),
          onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
        ),
        const SizedBox(height: 10),
        GradientButton(
          label: 'Multiple-choice practice',
          icon: Icons.quiz_rounded,
          onPressed: () => context.push('/foundations/quiz',
              extra: FoundationQuiz(
                area: _tab == 0 ? 'phrasal' : 'idioms',
                topic: _tab == 0 ? 'common phrasal verbs at work' : 'diplomatic and professional idioms',
                title: _tab == 0 ? 'Phrasal verbs' : 'Idioms',
                local: expressionQuestions(list),
              )),
        ),
        const SizedBox(height: 10),
        for (final e in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(e.text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                  SpeakButton('${e.text}. ${e.example}', Lang.en, size: 34),
                ]),
                Text(e.meaning, style: const TextStyle(height: 1.4)),
                const SizedBox(height: 4),
                Text('“${e.example}”', style: TextStyle(color: mutedText(context), fontStyle: FontStyle.italic, height: 1.4)),
              ]),
            ),
          ),
      ],
    );
  }
}

// ===========================================================================
// 3. Sentence Builder

class SentenceBuilderScreen extends ConsumerStatefulWidget {
  const SentenceBuilderScreen({super.key});
  @override
  ConsumerState<SentenceBuilderScreen> createState() => _SentenceBuilderScreenState();
}

class _SentenceBuilderScreenState extends ConsumerState<SentenceBuilderScreen> {
  String _mode = 'arrange';
  List<Map<String, dynamic>> _items = [];
  int _i = 0;
  bool _loading = false;
  String? _error;
  final _start = DateTime.now();
  int _done = 0;

  // arrange
  List<String> _pool = [], _built = [];
  // khmer / transform
  final _answer = TextEditingController();
  Map<String, dynamic>? _check;
  bool _checking = false;

  static const _modes = {
    'arrange': ('Arrange words', 'Put the words in the correct order'),
    'khmer': ('Khmer → English', 'Translate the Khmer sentence into English'),
    'transform': ('Simple → complex', 'Rewrite the sentence as instructed'),
    'free': ('Write your own', 'Write any sentence; AI corrects and explains'),
  };

  /// Built-in sentences to arrange (used first and when AI is unavailable).
  static final _localSentences = [
    for (final e in [...phrasalVerbs, ...idioms]) e.example,
    for (final n in grammarNotes) ...n.examples.where((x) => !x.contains('→') && !x.contains(':') && x.split(' ').length <= 16),
  ];

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _items = [];
      _i = 0;
      _check = null;
      _answer.clear();
    });
    final ctrl = ref.read(appProvider.notifier);
    final key = 'sent.$_mode';
    final seen = _recent(ctrl.data, key).toSet();
    var items = <Map<String, dynamic>>[];
    if (_mode == 'arrange') {
      items = [for (final s in _localSentences..shuffle()) if (!seen.contains(s)) {'sentence': s}].take(6).toList();
    }
    if (_mode == 'free') {
      items = [{'prompt': 'any sentence'}];
    } else if (items.length < 6) {
      try {
        final r = await ref.read(aiServiceProvider).run(AiTask.sentenceSet, {
          'mode': _mode,
          'count': 6,
          'en_level': ctrl.data.profile.enLevel,
          'avoid': _recent(ctrl.data, key).reversed.take(30).toList(),
        });
        items = [
          ...items,
          for (final x in (r['items'] as List? ?? const []))
            if (x is Map) {for (final e in x.entries) '${e.key}': '${e.value}'},
        ];
      } on AiException catch (e) {
        _error = e.message;
      }
    }
    if (!mounted) return;
    _remember(ctrl, key, [for (final x in items) '${x['sentence'] ?? x['km'] ?? x['source'] ?? ''}']);
    setState(() {
      _items = items.where((x) => x.values.every((v) => '$v'.trim().isNotEmpty)).toList();
      _loading = false;
    });
    _setupItem();
  }

  void _setupItem() {
    if (_i >= _items.length) return;
    final it = _items[_i];
    setState(() {
      _check = null;
      _answer.clear();
      if (_mode == 'arrange') {
        final words = '${it['sentence']}'.split(RegExp(r'\s+'));
        _pool = [...words]..shuffle();
        if (_pool.join(' ') == words.join(' ') && words.length > 2) _pool = [..._pool.reversed];
        _built = [];
      }
    });
  }

  String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();

  Future<void> _submit() async {
    final it = _items[_i];
    if (_mode == 'arrange') {
      final ok = _norm(_built.join(' ')) == _norm('${it['sentence']}');
      setState(() => _check = {'correct': ok, 'corrected': it['sentence'], 'explanation': ok ? 'Well done.' : 'Compare your order with the correct sentence.'});
      _done++;
      return;
    }
    final text = _answer.text.trim();
    if (text.isEmpty) return;
    setState(() => _checking = true);
    try {
      final r = await ref.read(aiServiceProvider).run(AiTask.sentenceCheck, {
        'mode': _mode,
        'prompt': it['km'] ?? it['source'] ?? 'any sentence',
        'instruction': it['instruction'] ?? '',
        'model': it['en'] ?? it['model'] ?? '',
        'answer': text,
      });
      if (mounted) setState(() => _check = r);
      _done++;
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _next() {
    if (_i + 1 >= _items.length) {
      if (_done > 0) {
        ref.read(appProvider.notifier).completeActivity(lang: Lang.en, skill: 'writing', label: '$_found · Sentence Builder', start: _start);
      }
      _load();
      return;
    }
    setState(() => _i++);
    _setupItem();
  }

  @override
  Widget build(BuildContext context) {
    final it = _i < _items.length ? _items[_i] : null;
    return PremiumPage(
      title: 'Sentence Builder',
      subtitle: _modes[_mode]!.$2,
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final m in _modes.entries)
            ChoiceChip(
              label: Text(m.value.$1),
              selected: _mode == m.key,
              onSelected: (_) {
                setState(() {
                  _mode = m.key;
                  _items = [];
                });
              },
            ),
        ]),
        const SizedBox(height: 12),
        if (_items.isEmpty && !_loading) GradientButton(label: 'Start', icon: Icons.play_arrow_rounded, onPressed: _load),
        if (_loading) const LoadingRow('Preparing sentences…'),
        if (_error != null) Text(_error!, style: const TextStyle(color: AppColors.error)),
        if (it != null) ...[
          Text('${_i + 1} of ${_items.length}', style: TextStyle(color: mutedText(context), fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          if (_mode == 'arrange') _arrange(context),
          if (_mode == 'khmer') _prompt(context, '${it['km']}', 'Write it in English'),
          if (_mode == 'transform') _prompt(context, '${it['source']}', '${it['instruction']}'),
          if (_mode == 'free') _prompt(context, 'Write a sentence about your work, study or a topic you like. Try a complex structure.', 'Your sentence'),
          const SizedBox(height: 10),
          if (_check == null)
            _checking
                ? const LoadingRow('AI is checking your sentence…')
                : GradientButton(label: 'Check', icon: Icons.check_rounded, onPressed: _submit)
          else ...[
            _result(context, _check!),
            const SizedBox(height: 10),
            GradientButton(label: _i + 1 >= _items.length ? 'New set' : 'Next', icon: Icons.arrow_forward_rounded, onPressed: _next),
          ],
        ],
      ],
    );
  }

  Widget _arrange(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(border: Border.all(color: AppColors.blue.withValues(alpha: 0.3)), borderRadius: BorderRadius.circular(12)),
            child: Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (i, w) in _built.indexed)
                ActionChip(
                  label: Text(w),
                  onPressed: _check != null
                      ? null
                      : () => setState(() {
                            _built.removeAt(i);
                            _pool.add(w);
                          }),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (i, w) in _pool.indexed)
              ActionChip(
                backgroundColor: AppColors.blue.withValues(alpha: 0.1),
                label: Text(w),
                onPressed: _check != null
                    ? null
                    : () => setState(() {
                          _pool.removeAt(i);
                          _built.add(w);
                        }),
              ),
          ]),
        ]),
      );

  Widget _prompt(BuildContext context, String text, String label) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, height: 1.4)),
          const SizedBox(height: 10),
          TextField(
            controller: _answer,
            enabled: _check == null,
            minLines: 2,
            maxLines: 5,
            maxLength: 600,
            decoration: InputDecoration(labelText: label),
          ),
        ]),
      );

  Widget _result(BuildContext context, Map<String, dynamic> r) {
    final ok = r['correct'] == true;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded, color: ok ? AppColors.english : AppColors.error),
          const SizedBox(width: 8),
          Text(ok ? 'Correct' : 'Not quite', style: TextStyle(fontWeight: FontWeight.w800, color: ok ? AppColors.english : AppColors.error)),
          if (r['score'] is num) Text('  ·  ${(r['score'] as num).round()}/10 (AI estimate)', style: TextStyle(color: mutedText(context))),
        ]),
        const SizedBox(height: 6),
        Text('${r['corrected']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.4)),
        if ('${r['explanation'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${r['explanation']}', style: const TextStyle(height: 1.4))),
        if ('${r['better'] ?? ''}'.isNotEmpty && r['better'] != r['corrected'])
          Padding(padding: const EdgeInsets.only(top: 6), child: Text('More natural: ${r['better']}', style: TextStyle(color: mutedText(context), fontStyle: FontStyle.italic))),
      ]),
    );
  }
}

// ===========================================================================
// 4. Vocabulary Master

class VocabMasterScreen extends ConsumerStatefulWidget {
  const VocabMasterScreen({super.key});
  @override
  ConsumerState<VocabMasterScreen> createState() => _VocabMasterScreenState();
}

class _VocabMasterScreenState extends ConsumerState<VocabMasterScreen> {
  String _cat = 'synonyms';
  String _topic = 'Environment';
  List<Map<String, dynamic>> _words = [];
  bool _loading = false;
  String? _error;

  static const _cats = {
    'synonyms': ('Synonyms & antonyms', Icons.compare_arrows_rounded),
    'families': ('Word families', Icons.account_tree_rounded),
    'academic': ('Academic vocabulary', Icons.school_rounded),
    'collocations': ('Collocations', Icons.link_rounded),
    'topic': ('By topic', Icons.topic_rounded),
    'library': ('From Library Resources', Icons.local_library_rounded),
  };
  static const _topics = ['Environment', 'Economy & Trade', 'Education', 'Health', 'Technology', 'Diplomacy & International Relations', 'Agriculture', 'Law & Government', 'Media', 'Urban development'];

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _words = [];
    });
    final ctrl = ref.read(appProvider.notifier);
    try {
      if (_cat == 'library') {
        _words = await _libraryWords();
        if (_words.isEmpty) _error = Backend.signedIn ? 'No vocabulary in Library Resources yet.' : 'Sign in to review Library words.';
      } else {
        final key = 'vocab.$_cat${_cat == 'topic' ? '.$_topic' : ''}';
        final r = await ref.read(aiServiceProvider).run(AiTask.vocabSet, {
          'category': _cat,
          'topic': _topic,
          'count': 8,
          'avoid': _recent(ctrl.data, key).reversed.take(120).toList(),
        });
        _words = [for (final w in (r['words'] as List? ?? const [])) if (w is Map) Map<String, dynamic>.from(w)];
        _remember(ctrl, key, [for (final w in _words) '${w['word']}']);
      }
    } on AiException catch (e) {
      _error = e.message;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<List<Map<String, dynamic>>> _libraryWords() async {
    if (!Backend.signedIn) return const [];
    try {
      final rows = await Supabase.instance.client.from('library_items').select('title,lesson').eq('published', true).eq('status', 'ready');
      final out = <Map<String, dynamic>>[];
      for (final r in rows) {
        for (final v in ((r['lesson'] as Map?)?['vocabulary'] as List? ?? const [])) {
          if (v is Map && '${v['term'] ?? ''}'.isNotEmpty) {
            out.add({'word': v['term'], 'meaning': v['meaning'] ?? '', 'example': v['example'] ?? '', 'source': r['title']});
          }
        }
      }
      out.shuffle();
      return out.take(12).toList();
    } catch (_) {
      return const [];
    }
  }

  List<Map<String, dynamic>> _quiz() {
    final r = Random();
    final out = <Map<String, dynamic>>[];
    for (final w in _words) {
      final wrong = ([..._words]..remove(w)..shuffle(r)).take(3).map((x) => '${x['meaning']}').toList();
      if (wrong.length < 3) continue;
      final opts = ['${w['meaning']}', ...wrong]..shuffle(r);
      out.add({'q': 'What does "${w['word']}" mean?', 'options': opts, 'answer': opts.indexOf('${w['meaning']}'), 'explanation': '${w['example'] ?? ''}'});
      final syn = (w['synonyms'] as List? ?? const []).map((e) => '$e').where((e) => e.isNotEmpty).toList();
      if (syn.isNotEmpty) {
        final others = [for (final x in _words) if (x != w) '${x['word']}']..shuffle(r);
        final o = [syn.first, ...others.take(3)]..shuffle(r);
        out.add({'q': 'Which word is closest in meaning to "${w['word']}"?', 'options': o, 'answer': o.indexOf(syn.first), 'explanation': 'Synonyms: ${syn.join(', ')}'});
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    return PremiumPage(
      title: 'Vocabulary Master',
      subtitle: 'New words each time · AI-written lists can contain mistakes',
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in _cats.entries)
            ChoiceChip(
              avatar: Icon(c.value.$2, size: 18),
              label: Text(c.value.$1),
              selected: _cat == c.key,
              onSelected: (_) => setState(() {
                _cat = c.key;
                _words = [];
              }),
            ),
        ]),
        if (_cat == 'topic') ...[
          const SizedBox(height: 10),
          PremiumDropdown<String>(
            label: 'Topic',
            icon: Icons.topic_rounded,
            value: _topic,
            items: [for (final t in _topics) (t, t, Icons.label_rounded)],
            onChanged: (v) => setState(() {
              _topic = v ?? _topic;
              _words = [];
            }),
          ),
        ],
        const SizedBox(height: 12),
        GradientButton(label: _words.isEmpty ? 'Get words' : 'New words', icon: Icons.auto_awesome_rounded, onPressed: _loading ? null : _load),
        if (_loading) const LoadingRow('Choosing words…'),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: AppColors.error))),
        const SizedBox(height: 10),
        for (final w in _words) _wordCard(context, w),
        if (_words.length >= 4) ...[
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => context.push('/foundations/quiz', extra: FoundationQuiz(area: 'vocab', topic: _cats[_cat]!.$1, title: 'Vocabulary practice', local: _quiz())),
            icon: const Icon(Icons.quiz_rounded),
            label: const Text('Practise these words'),
          ),
        ],
      ],
    );
  }

  Widget _wordCard(BuildContext context, Map<String, dynamic> w) {
    List<String> l(String k) => [for (final x in (w[k] as List? ?? const [])) '$x'];
    Widget row(String label, List<String> xs) => xs.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text.rich(TextSpan(children: [
              TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
              TextSpan(text: xs.join(', ')),
            ])),
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '${w['word']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                if ('${w['pos'] ?? ''}'.isNotEmpty) TextSpan(text: '  ${w['pos']}', style: TextStyle(color: mutedText(context), fontStyle: FontStyle.italic)),
              ])),
            ),
            SpeakButton('${w['word']}', Lang.en, size: 34),
          ]),
          Text('${w['meaning']}', style: const TextStyle(height: 1.4)),
          if ('${w['example'] ?? ''}'.isNotEmpty) Text('“${w['example']}”', style: TextStyle(color: mutedText(context), fontStyle: FontStyle.italic, height: 1.4)),
          row('Synonyms', l('synonyms')),
          row('Antonyms', l('antonyms')),
          row('Word family', l('family')),
          row('Collocations', l('collocations')),
          if (w['source'] != null) row('From', ['${w['source']}']),
        ]),
      ),
    );
  }
}

// ===========================================================================
// 5. Professional Writing

class ProWritingScreen extends ConsumerStatefulWidget {
  const ProWritingScreen({super.key});
  @override
  ConsumerState<ProWritingScreen> createState() => _ProWritingScreenState();
}

class _ProWritingScreenState extends ConsumerState<ProWritingScreen> {
  WritingGuide _g = writingGuides.first;
  Map<String, dynamic>? _task;
  Map<String, dynamic>? _review;
  bool _busy = false;
  final _text = TextEditingController();
  final _start = DateTime.now();

  @override
  void initState() {
    super.initState();
    _text.text = ref.read(appProvider).data.drafts['found.writing.draft'] ?? '';
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _newTask() async {
    setState(() => _busy = true);
    final ctrl = ref.read(appProvider.notifier);
    try {
      final r = await ref.read(aiServiceProvider).run(AiTask.writingTask, {
        'type': _g.title,
        'en_level': ctrl.data.profile.enLevel,
        'avoid': _recent(ctrl.data, 'writing.${_g.id}').reversed.take(8).toList(),
      });
      _remember(ctrl, 'writing.${_g.id}', ['${r['task']}']);
      if (mounted) {
        setState(() {
          _task = r;
          _review = null;
        });
      }
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() async {
    final text = _text.text.trim();
    if (text.split(RegExp(r'\s+')).length < 20) {
      showMessage(context, 'Write at least 20 words first.');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await ref.read(aiServiceProvider).run(AiTask.writingReview, {
        'type': _g.title,
        'task': _task == null ? '' : '${_task!['task']} Points: ${(_task!['points'] as List? ?? const []).join('; ')}',
        'text': text,
      });
      if (!mounted) return;
      setState(() => _review = r);
      ref.read(appProvider.notifier).completeActivity(
            lang: Lang.en,
            skill: 'writing',
            label: '$_found · ${_g.title}',
            start: _start,
            score: (r['score'] is num) ? (r['score'] as num).toDouble() : null,
            max: (r['score'] is num) ? 10 : null,
            source: ScoreSource.aiEstimate,
          );
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _review;
    return PremiumPage(
      title: 'Professional Writing',
      subtitle: 'Write, then get AI grammar and style correction',
      children: [
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final g in writingGuides)
            ChoiceChip(
              label: Text(g.title),
              selected: _g == g,
              onSelected: (_) => setState(() {
                _g = g;
                _task = null;
                _review = null;
              }),
            ),
        ]),
        const SizedBox(height: 12),
        AppCard(
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            title: Text('How to write: ${_g.title.toLowerCase()}', style: const TextStyle(fontWeight: FontWeight.w800)),
            children: [
              for (final (i, s) in _g.structure.indexed) Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('${i + 1}. $s', style: const TextStyle(height: 1.4)))),
              const SizedBox(height: 6),
              const Align(alignment: Alignment.centerLeft, child: Text('Useful phrases', style: TextStyle(fontWeight: FontWeight.w800))),
              for (final p in _g.phrases) Align(alignment: Alignment.centerLeft, child: Text('• $p', style: const TextStyle(height: 1.5, fontStyle: FontStyle.italic))),
              const SizedBox(height: 6),
              for (final t in _g.tips) Align(alignment: Alignment.centerLeft, child: Text('Tip: $t', style: TextStyle(color: mutedText(context), height: 1.4))),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_task != null)
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Your task', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${_task!['task']}', style: const TextStyle(height: 1.4)),
              if ('${_task!['recipient'] ?? ''}'.isNotEmpty) Text('To: ${_task!['recipient']}', style: TextStyle(color: mutedText(context))),
              for (final p in (_task!['points'] as List? ?? const [])) Text('• $p', style: const TextStyle(height: 1.4)),
              if ('${_task!['length'] ?? ''}'.isNotEmpty) Text('Length: ${_task!['length']}', style: TextStyle(color: mutedText(context))),
            ]),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(onPressed: _busy ? null : _newTask, icon: const Icon(Icons.auto_awesome_rounded), label: Text(_task == null ? 'Give me a task' : 'Another task')),
        ),
        TextField(
          controller: _text,
          minLines: 8,
          maxLines: 20,
          maxLength: 6000,
          decoration: InputDecoration(labelText: 'Your ${_g.title.toLowerCase()}', alignLabelWithHint: true),
          onChanged: (v) => ref.read(appProvider.notifier).setDraft('found.writing.draft', v),
        ),
        const SizedBox(height: 8),
        _busy ? const LoadingRow('AI is working…') : GradientButton(label: 'Check grammar and style', icon: Icons.spellcheck_rounded, onPressed: _check),
        if (r != null) ...[
          const SectionTitle('AI review'),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (r['score'] is num) Text('AI estimate: ${(r['score'] as num).round()}/10 (not an official score)', style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${r['summary']}', style: const TextStyle(height: 1.4)),
              if ('${r['tone'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Tone: ${r['tone']}', style: const TextStyle(height: 1.4))),
            ]),
          ),
          for (final i in (r['issues'] as List? ?? const []))
            if (i is Map)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: AppCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${i['original']}', style: const TextStyle(color: AppColors.error, decoration: TextDecoration.lineThrough)),
                    Text('${i['better']}', style: const TextStyle(color: AppColors.english, fontWeight: FontWeight.w700)),
                    Text('${i['why']}', style: TextStyle(color: mutedText(context), height: 1.4)),
                  ]),
                ),
              ),
          if ((r['structure'] as List? ?? const []).isNotEmpty) ...[
            const SectionTitle('Structure'),
            AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final s in r['structure'] as List) Text('• $s', style: const TextStyle(height: 1.5))])),
          ],
          const SectionTitle('Improved version'),
          AppCard(child: SelectableText('${r['rewrite']}', style: const TextStyle(height: 1.5))),
        ],
      ],
    );
  }
}
