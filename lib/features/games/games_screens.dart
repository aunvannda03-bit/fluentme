import 'dart:convert';
import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/backend.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/diplomacy_content.dart';
import '../../data/content/english_content.dart';
import '../../data/fresh.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../diplomacy/diplomacy_hub.dart' show cleanQuestions;

/// Facts used in the Diplomacy Knowledge quiz (stable, well-established facts).
const diplomacyFacts = <(String, List<String>, int)>[
  ('In which year was the United Nations founded?', ['1919', '1945', '1955', '1961'], 1),
  ('Where was the UN Charter signed?', ['New York', 'Geneva', 'San Francisco', 'London'], 2),
  ('Where are the UN headquarters?', ['Geneva', 'New York', 'Vienna', 'Paris'], 1),
  ('How many members does the UN Security Council have?', ['5', '10', '15', '193'], 2),
  ('How many permanent members does the Security Council have?', ['3', '5', '7', '10'], 1),
  ('How many Member States does the United Nations have?', ['150', '178', '193', '201'], 2),
  ('How many votes does each Member State have in the General Assembly?', ['One', 'It depends on population', 'Two', 'It depends on budget contributions'], 0),
  ('Where does the International Court of Justice sit?', ['The Hague', 'Brussels', 'Geneva', 'Strasbourg'], 0),
  ('How many Sustainable Development Goals are there?', ['8', '12', '17', '21'], 2),
  ('In which year were the Sustainable Development Goals adopted?', ['2000', '2010', '2015', '2020'], 2),
  ('How many official languages does the United Nations have?', ['Two', 'Four', 'Six', 'Eight'], 2),
  ('In which year was ASEAN founded?', ['1955', '1967', '1975', '1999'], 1),
  ('In which city was ASEAN founded?', ['Jakarta', 'Bangkok', 'Manila', 'Kuala Lumpur'], 1),
  ('Where is the ASEAN Secretariat?', ['Jakarta', 'Singapore', 'Phnom Penh', 'Bangkok'], 0),
  ('When did Cambodia join ASEAN?', ['1967', '1984', '1999', '2004'], 2),
  ('When did Cambodia become a member of the United Nations?', ['1945', '1955', '1970', '1993'], 1),
  ('In which year was the World Trade Organization established?', ['1947', '1975', '1995', '2001'], 2),
  ('Where are the WTO headquarters?', ['Geneva', 'New York', 'Brussels', 'Washington, D.C.'], 0),
  ('In which year did Cambodia join the WTO?', ['1995', '1999', '2004', '2010'], 2),
  ('Where is UNESCO headquartered?', ['Rome', 'Paris', 'Vienna', 'Nairobi'], 1),
  ('Which treaty sets the main rules for diplomatic missions and immunities?', ['Vienna Convention on Diplomatic Relations (1961)', 'Treaty of Versailles (1919)', 'Geneva Convention (1949)', 'Paris Agreement (2015)'], 0),
  ('The IMF and the World Bank were created at which conference?', ['Yalta', 'Bretton Woods', 'Potsdam', 'Bandung'], 1),
  ('What is ASEAN\'s motto?', ['Unity in Diversity', 'One Vision, One Identity, One Community', 'Peace and Prosperity', 'Together We Rise'], 1),
  ('Who appoints the UN Secretary-General?', ['The Security Council alone', 'The General Assembly, on the recommendation of the Security Council', 'The International Court of Justice', 'A vote of all citizens'], 1),
  ('A diplomat declared "persona non grata" must usually…', ['receive a medal', 'leave the host country', 'become an ambassador', 'sign a treaty'], 1),
  ('Where is the UN Human Rights Council based?', ['New York', 'Geneva', 'The Hague', 'Vienna'], 1),
  ('Where are the World Health Organization headquarters?', ['Geneva', 'Paris', 'Rome', 'London'], 0),
  ('Where is the Food and Agriculture Organization (FAO) headquartered?', ['Rome', 'Geneva', 'Nairobi', 'Bangkok'], 0),
  ('In which year was the Universal Declaration of Human Rights adopted?', ['1945', '1948', '1966', '1989'], 1),
  ('In which year was the Paris Agreement on climate change adopted?', ['1997', '2009', '2015', '2021'], 2),
  ('The Vienna Convention on Consular Relations was adopted in…', ['1951', '1961', '1963', '1969'], 2),
  ('What is the main judicial organ of the United Nations?', ['International Criminal Court', 'International Court of Justice', 'Human Rights Council', 'Security Council'], 1),
  ('How many judges sit on the International Court of Justice?', ['9', '12', '15', '21'], 2),
  ('How long is the term of a non-permanent Security Council member?', ['One year', 'Two years', 'Four years', 'Five years'], 1),
  ('Which UN body approves the UN budget?', ['The Security Council', 'The Secretariat', 'The General Assembly', 'The Economic and Social Council'], 2),
  ('When did the ASEAN Charter enter into force?', ['1967', '1999', '2008', '2015'], 2),
  ('What is the working language of ASEAN?', ['English', 'French', 'Malay', 'Chinese'], 0),
  ('Who leads an embassy?', ['A consul', 'An ambassador', 'An attaché', 'A chargé de mission'], 1),
  ('Which office mainly helps a country\'s citizens abroad with passports and visas?', ['A consulate', 'A parliament', 'A ministry of finance', 'A central bank'], 0),
  ('In which year did Cambodia hold the ASEAN chairmanship most recently before 2023?', ['2012', '2018', '2020', '2022'], 3),
  ('Where is UNICEF headquartered?', ['Geneva', 'New York', 'Vienna', 'Paris'], 1),
  ('How many member states did ASEAN have after Cambodia joined in 1999?', ['5', '8', '10', '12'], 2),
];

const quizModes = [
  ('vocab', 'English Vocabulary', Icons.abc_rounded, Color(0xFF2F7BFF)),
  ('dictionary', 'Diplomatic Dictionary', Icons.menu_book_rounded, Color(0xFF7B4FE0)),
  ('khmer', 'Khmer ↔ English', Icons.translate_rounded, Color(0xFF0FA3B1)),
  ('facts', 'Diplomacy Knowledge', Icons.public_rounded, Color(0xFF1F9D57)),
  ('library', 'Library questions', Icons.local_library_rounded, Color(0xFF0E7C86)),
  ('mixed', 'All (mixed)', Icons.shuffle_rounded, Color(0xFFE0442B)),
];

const hangmanSources = [
  ('all', 'All (mixed)', Icons.shuffle_rounded, Color(0xFFE0442B)),
  ('dictionary', 'Diplomatic Dictionary', Icons.menu_book_rounded, Color(0xFF7B4FE0)),
  ('vocab', 'English Vocabulary', Icons.abc_rounded, Color(0xFF2F7BFF)),
  ('general', 'Library: General Knowledge', Icons.public_rounded, Color(0xFF1F9D57)),
  ('other', 'Library: Others', Icons.folder_rounded, Color(0xFF0E7C86)),
];

/// Published library lessons of the given types (signed-in only).
Future<List<Map<String, dynamic>>> _libraryLessons(List<String> categories) async {
  if (!Backend.signedIn) return const [];
  try {
    final rows = await Supabase.instance.client
        .from('library_items')
        .select('title,category,lesson,content_text')
        .inFilter('category', categories)
        .eq('published', true)
        .eq('status', 'ready');
    return [for (final r in rows) if (r['lesson'] is Map) Map<String, dynamic>.from(r)];
  } catch (_) {
    return const [];
  }
}

// ===========================================================================

class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    int best(String k) => int.tryParse(d.drafts['game.$k'] ?? '') ?? 0;
    return PremiumPage(
      title: 'Games',
      subtitle: 'Strengthen your English and diplomatic knowledge',
      children: [
        _GameBanner(
          title: 'Quiz',
          subtitle: '10 to 50 questions · score out of 100',
          colors: const [Color(0xFF2F7BFF), Color(0xFF6A3DF0)],
          icon: Icons.quiz_rounded,
          stat: 'Best ${best('quiz.best')}/100',
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: [
            for (final (id, label, icon, color) in quizModes)
              _ModeTile(label: label, icon: icon, color: color, sub: 'Best ${best('quiz.best.$id')}/100', onTap: () => context.push('/games/quiz/$id')),
          ],
        ),
        const SizedBox(height: 18),
        _GameBanner(
          title: 'Hangman',
          subtitle: 'Guess the word from the clue before the bridge falls',
          colors: const [Color(0xFF1F2933), Color(0xFF3E4C59)],
          icon: Icons.spellcheck_rounded,
          stat: 'Best streak ${best('hangman.best')}',
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.6,
          children: [
            for (final (id, label, icon, color) in hangmanSources)
              _ModeTile(label: label, icon: icon, color: color, sub: 'Best streak ${best('hangman.best.$id')}', onTap: () => context.push('/games/hangman/$id')),
          ],
        ),
        const SizedBox(height: 10),
        Text('Library modes use documents the administrator publishes in Library Resources (General Knowledge and Others for Hangman).',
            style: TextStyle(fontSize: 12, color: mutedText(context))),
      ],
    );
  }
}

class _GameBanner extends StatelessWidget {
  const _GameBanner({required this.title, required this.subtitle, required this.colors, required this.icon, required this.stat});
  final String title, subtitle, stat;
  final List<Color> colors;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(children: [
          Icon(icon, color: Colors.white, size: 42),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              Text(subtitle, style: const TextStyle(color: Colors.white, fontSize: 13)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
            child: Text(stat, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ]),
      );
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.label, required this.icon, required this.color, required this.sub, required this.onTap});
  final String label, sub;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(12),
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(radius: 16, backgroundColor: color.withValues(alpha: 0.14), child: Icon(icon, color: color, size: 18)),
            const Spacer(),
            Icon(Icons.play_arrow_rounded, color: color),
          ]),
          const Spacer(),
          Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, height: 1.15)),
          Text(sub, style: TextStyle(fontSize: 11.5, color: mutedText(context))),
        ]),
      );
}

// ===========================================================================
// Quiz

class _Q {
  _Q(this.q, this.options, this.answer, this.tag, [this.explanation = '']);
  final String q;
  final String explanation;
  final List<String> options;
  final int answer;
  final String tag;
}

_Q _choice(Random r, String q, String correct, List<String> pool, String tag) {
  final wrong = ([...pool]..remove(correct)..shuffle(r)).toSet().where((x) => x != correct).take(3).toList();
  final opts = [correct, ...wrong]..shuffle(r);
  return _Q(q, opts, opts.indexOf(correct), tag);
}

String quizId(String q) => textId(q);

/// How many questions a mode can offer.
int quizPoolSize(String mode, int libraryCount) => switch (mode) {
      'vocab' => englishWords.length * 2,
      'dictionary' || 'khmer' => dipTerms.length,
      'facts' => diplomacyFacts.length,
      'library' => libraryCount,
      _ => englishWords.length + dipTerms.length * 2 + diplomacyFacts.length + libraryCount,
    };

List<_Q> buildQuiz(String mode, List<Map<String, dynamic>> libraryQs, {Random? rnd, int count = 10, Set<String> seen = const {}}) {
  final r = rnd ?? Random();
  List<_Q> vocab() => [
        for (final w in englishWords) _choice(r, 'Which word means: "${w.meaning}"?', w.word, [for (final x in englishWords) x.word], 'Vocabulary'),
        for (final w in englishWords) _choice(r, 'What does "${w.word}" mean?', w.meaning, [for (final x in englishWords) x.meaning], 'Vocabulary'),
      ];
  List<_Q> dict() => [
        for (final t in dipTerms) _choice(r, t.def, t.term, [for (final x in dipTerms) if (x.cat == t.cat || r.nextBool()) x.term], t.cat.label),
      ];
  List<_Q> khmer() => [
        for (final t in dipTerms)
          r.nextBool()
              ? _choice(r, 'What is the Khmer for "${t.term}"?', t.km, [for (final x in dipTerms) x.km], 'Khmer')
              : _choice(r, 'Which English term means "${t.km}"?', t.term, [for (final x in dipTerms) x.term], 'Khmer'),
      ];
  List<_Q> facts() => [
        for (final (q, o, a) in diplomacyFacts)
          () {
            final opts = [...o]..shuffle(r);
            return _Q(q, opts, opts.indexOf(o[a]), 'Knowledge');
          }(),
      ];
  List<_Q> lib() => [
        for (final q in libraryQs)
          () {
            final opts = [...(q['options'] as List<String>)];
            final correct = opts[q['answer'] as int];
            opts.shuffle(r);
            return _Q(q['q'] as String, opts, opts.indexOf(correct), 'Library', '${q['explanation'] ?? ''}');
          }(),
      ];
  final all = switch (mode) {
    'vocab' => vocab(),
    'dictionary' => dict(),
    'khmer' => khmer(),
    'facts' => facts(),
    'library' => lib(),
    _ => [...vocab(), ...dict(), ...khmer(), ...facts(), ...lib()],
  };
  // Questions not seen recently come first, so replays bring new ones.
  all.shuffle(r);
  all.sort((a, b) => (seen.contains(quizId(a.q)) ? 1 : 0) - (seen.contains(quizId(b.q)) ? 1 : 0));
  final unique = <String>{};
  final picked = all.where((q) => q.options.length >= 2 && q.answer >= 0 && unique.add(q.q)).take(count).toList();
  if (picked.length < count && mode != 'library' && mode != 'mixed') {
    // Not enough in this mode: top up from the other built-in modes.
    final seenQ = {for (final q in picked) q.q};
    final extra = [...vocab(), ...dict(), ...khmer(), ...facts()]..shuffle(r);
    extra.sort((a, b) => (seen.contains(quizId(a.q)) ? 1 : 0) - (seen.contains(quizId(b.q)) ? 1 : 0));
    for (final q in extra) {
      if (picked.length >= count) break;
      if (seenQ.add(q.q)) picked.add(q);
    }
  }
  return picked;
}

class QuizGameScreen extends ConsumerStatefulWidget {
  const QuizGameScreen({super.key, required this.mode});
  final String mode;
  @override
  ConsumerState<QuizGameScreen> createState() => _QuizGameScreenState();
}

class _QuizGameScreenState extends ConsumerState<QuizGameScreen> {
  static const _seconds = 60;
  List<_Q>? _qs;
  List<Map<String, dynamic>>? _libQs;
  List<Map<String, dynamic>> _docs = const [];
  bool _making = false;
  String _makeMsg = '';
  int _count = 10;
  bool _started = false;
  int _i = 0, _correct = 0, _streak = 0, _left = _seconds;
  int? _picked;
  bool _over = false;
  Timer? _timer;
  final _wrong = <_Q>[];
  final _start = DateTime.now();

  String get _label => quizModes.firstWhere((m) => m.$1 == widget.mode, orElse: () => quizModes.last).$2;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    var libQs = <Map<String, dynamic>>[];
    if (widget.mode == 'library' || widget.mode == 'mixed') {
      final docs = await _libraryLessons(const ['general', 'other', 'diplomatic', 'note_verbale', 'vocabulary', 'grammar', 'ielts']);
      libQs = [for (final d in docs) ...cleanQuestions((d['lesson'] as Map)['quiz'])];
      _docs = docs;
    }
    if (!mounted) return;
    setState(() => _libQs = libQs);
  }

  bool get _aiLibrary => widget.mode == 'library' && _docs.isNotEmpty && ref.read(aiServiceProvider).available;

  int get _available => _aiLibrary ? 50 : max(quizPoolSize(widget.mode, _libQs?.length ?? 0), widget.mode == 'library' ? 0 : 50);

  /// Fresh "thinking" questions written by AI from random parts of the documents.
  Future<List<Map<String, dynamic>>> _aiQuestions(int count) async {
    final r = Random();
    final out = <Map<String, dynamic>>[];
    final ctrl = ref.read(appProvider.notifier);
    List<String> recent = const [];
    try {
      recent = [for (final x in (jsonDecode(ctrl.data.drafts['quiz.lib.recent'] ?? '[]') as List)) '$x'];
    } catch (_) {}
    while (out.length < count) {
      final n = min(25, count - out.length);
      if (mounted) setState(() => _makeMsg = 'Writing questions ${out.length + 1}–${out.length + n} of $count from your library…');
      final docs = ([..._docs]..shuffle(r)).take(4).map((d) {
        final lesson = d['lesson'] as Map;
        final text = '${d['content_text'] ?? ''}';
        final start = text.length > 3500 ? r.nextInt(text.length - 3500) : 0;
        return {
          'title': d['title'],
          'category': d['category'],
          'summary': '${lesson['summary'] ?? ''}',
          'terms': [for (final v in (lesson['vocabulary'] as List? ?? const [])) if (v is Map) '${v['term']}: ${v['meaning'] ?? ''}'],
          'excerpt': text.substring(start, min(text.length, start + 3500)),
        };
      }).toList();
      final res = await ref.read(aiServiceProvider).run(
        AiTask.libraryQuiz,
        {'count': n, 'docs': docs, 'avoid': [...recent.reversed.take(60), for (final q in out) q['q']]},
        validate: (j) => cleanQuestions(j['questions']).length == n,
      );
      final seenText = {...recent.map((x) => x.toLowerCase()), for (final q in out) '${q['q']}'.toLowerCase()};
      out.addAll(cleanQuestions(res['questions']).where((q) => !seenText.contains('${q['q']}'.toLowerCase())));
    }
    final all = [...recent, for (final q in out) '${q['q']}'];
    ctrl.setDraft('quiz.lib.recent', jsonEncode(all.length > 150 ? all.sublist(all.length - 150) : all));
    return out;
  }

  /// Score out of 100.
  int get _score => _qs == null || _qs!.isEmpty ? 0 : (100 * _correct / _qs!.length).round();

  Future<void> _begin() async {
    var lib = _libQs ?? const <Map<String, dynamic>>[];
    if (_aiLibrary) {
      setState(() => _making = true);
      try {
        lib = await _aiQuestions(_count);
      } on AiException catch (e) {
        if (mounted) showMessage(context, '${e.message} Using saved library questions instead.');
      } finally {
        if (mounted) setState(() => _making = false);
      }
      if (!mounted) return;
    }
    setState(() {
      _qs = buildQuiz(widget.mode, lib,
          count: min(_count, widget.mode == 'library' ? lib.length : _count), seen: {...?ref.read(appProvider).data.seen['quiz.seen']});
      _started = true;
      _i = 0;
      _correct = 0;
      _streak = 0;
      _picked = null;
      _over = false;
      _wrong.clear();
    });
    if (_qs!.isNotEmpty) _tick();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tick() {
    _timer?.cancel();
    _left = _seconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _picked != null || _over) return;
      setState(() => _left--);
      if (_left <= 0) _answer(-1);
    });
  }

  void _answer(int i) {
    if (_picked != null || _qs == null) return;
    final q = _qs![_i];
    final right = i == q.answer;
    setState(() {
      _picked = i;
      if (right) {
        _streak++;
        _correct++;
      } else {
        _streak = 0;
        _wrong.add(q);
      }
    });
    _timer?.cancel();
    ref.read(appProvider.notifier).markSeen('quiz.seen', [quizId(q.q)]);
  }

  void _next() {
    if (_i + 1 >= _qs!.length) {
      _finish();
    } else {
      setState(() {
        _i++;
        _picked = null;
      });
      _tick();
    }
  }

  void _finish() {
    _timer?.cancel();
    setState(() => _over = true);
    final ctrl = ref.read(appProvider.notifier);
    final d = ctrl.data;
    for (final k in ['quiz.best', 'quiz.best.${widget.mode}']) {
      if (_score > (int.tryParse(d.drafts['game.$k'] ?? '') ?? 0)) ctrl.setDraft('game.$k', '$_score');
    }
    ctrl.completeActivity(lang: Lang.en, skill: 'vocabulary', label: 'Game · Quiz · $_label', start: _start, score: _correct.toDouble(), max: _qs!.length.toDouble(), source: ScoreSource.objective);
  }

  void _restart() => setState(() {
        _started = false;
        _over = false;
      });

  @override
  Widget build(BuildContext context) {
    final qs = _qs;
    final playing = _started && qs != null && qs.isNotEmpty && !_over;
    return PremiumPage(
      title: 'Quiz · $_label',
      header: !playing
          ? null
          : Row(children: [
              _chip(Icons.check_circle_rounded, '$_correct/${qs.length}'),
              const Spacer(),
              _chip(Icons.local_fire_department_rounded, '$_streak'),
              const SizedBox(width: 8),
            ]),
      children: [
        if (!_started) ..._setup(),
        if (_started && qs != null && qs.isEmpty)
          AppCard(
            child: Text(
              widget.mode == 'library'
                  ? 'No library questions yet. Sign in, and when the administrator publishes documents, their quizzes appear here.'
                  : 'No questions available.',
              style: TextStyle(color: mutedText(context)),
            ),
          ),
        if (playing) ..._question(qs[_i], qs.length),
        if (_over) ..._results(),
      ],
    );
  }

  List<Widget> _setup() {
    if (_libQs == null) return const [LoadingRow('Preparing questions…')];
    final avail = _available;
    return [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('How many questions?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            _aiLibrary
                ? 'AI writes new questions that test understanding of your library documents · $_seconds seconds each · score out of 100'
                : '$_seconds seconds each · score out of 100',
            style: TextStyle(color: mutedText(context), fontSize: 13),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final n in const [10, 20, 30, 40, 50])
              ChoiceChip(label: Text('$n'), selected: _count == n, onSelected: _making ? null : (_) => setState(() => _count = n)),
          ]),
          if (widget.mode == 'library' && _count > avail)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('This mode has $avail questions, so you will get $avail.', style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w600)),
            ),
        ]),
      ),
      const SizedBox(height: 14),
      GradientButton(label: _making ? 'Preparing…' : 'Start quiz', icon: Icons.play_arrow_rounded, onPressed: avail == 0 || _making ? null : _begin),
      if (_making) LoadingRow(_makeMsg),
    ];
  }

  Widget _chip(IconData icon, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [Icon(icon, color: AppColors.amber, size: 18), const SizedBox(width: 4), Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))]),
      );

  List<Widget> _question(_Q q, int total) => [
        Row(children: [
          Text('Question ${_i + 1} of $total', style: const TextStyle(fontWeight: FontWeight.w700)),
          const Spacer(),
          TagPill(q.tag, filled: false),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: _left / _seconds,
            minHeight: 8,
            color: _left <= 10 ? AppColors.error : AppColors.blue,
            backgroundColor: AppColors.blue.withValues(alpha: 0.12),
          ),
        ),
        Align(alignment: Alignment.centerRight, child: Text('${_left}s', style: TextStyle(fontWeight: FontWeight.w800, color: _left <= 10 ? AppColors.error : mutedText(context)))),
        const SizedBox(height: 8),
        AppCard(child: Text(q.q, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.35))),
        const SizedBox(height: 12),
        for (var o = 0; o < q.options.length; o++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: _picked == null
                  ? (isDark(context) ? const Color(0xFF142039) : Colors.white)
                  : (o == q.answer ? AppColors.success.withValues(alpha: 0.18) : (o == _picked ? AppColors.error.withValues(alpha: 0.18) : (isDark(context) ? const Color(0xFF142039) : Colors.white))),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _picked == null ? () => _answer(o) : null,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    CircleAvatar(radius: 14, backgroundColor: AppColors.blue.withValues(alpha: 0.12), child: Text(String.fromCharCode(65 + o), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.blue))),
                    const SizedBox(width: 12),
                    Expanded(child: Text(q.options[o], style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600))),
                    if (_picked != null && o == q.answer) const Icon(Icons.check_circle_rounded, color: AppColors.success),
                    if (_picked != null && o == _picked && o != q.answer) const Icon(Icons.cancel_rounded, color: AppColors.error),
                  ]),
                ),
              ),
            ),
          ),
        if (_picked == -1) const Text("Time's up!", textAlign: TextAlign.center, style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w800)),
        if (_picked != null && q.explanation.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(q.explanation, style: TextStyle(color: mutedText(context), height: 1.4)),
          ),
        const SizedBox(height: 6),
        GradientButton(
          label: _picked == null ? 'Skip' : (_i + 1 >= total ? 'See my score' : 'Next question'),
          icon: Icons.arrow_forward_rounded,
          onPressed: () {
            if (_picked == null) _answer(-2);
            _next();
          },
        ),
      ];

  List<Widget> _results() {
    final best = int.tryParse(ref.read(appProvider).data.drafts['game.quiz.best.${widget.mode}'] ?? '') ?? _score;
    return [
      AppCard(
        gradient: Premium.gradient,
        child: Column(children: [
          const Icon(Icons.emoji_events_rounded, color: AppColors.amber, size: 56),
          Text('$_score / 100', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w800)),
          Text('$_correct of ${_qs!.length} correct', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text('Best: $best / 100', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        ]),
      ),
      if (_wrong.isNotEmpty) ...[
        const SectionTitle('Review'),
        for (final q in _wrong)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(q.q, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('Answer: ${q.options[q.answer]}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
      ],
      const SizedBox(height: 10),
      GradientButton(label: 'Play again', icon: Icons.replay_rounded, onPressed: _restart),
    ];
  }
}

// ===========================================================================
// Hangman

class HangWord {
  const HangWord(this.answer, this.clue);
  final String answer;
  final String clue;
}

/// Upper-cases an answer and rejects anything with characters we cannot type.
String? cleanAnswer(String raw) {
  final a = raw.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  if (a.length < 3 || a.length > 24) return null;
  if (!RegExp(r"^[A-Z][A-Z '\-]*[A-Z]$").hasMatch(a)) return null;
  return a;
}

List<HangWord> builtInWords(String source) => switch (source) {
      'vocab' => [
          for (final w in englishWords)
            if (cleanAnswer(w.word) case final a?) HangWord(a, w.meaning),
        ],
      _ => [
          for (final t in dipTerms)
            if (cleanAnswer(t.term) case final a?) HangWord(a, t.def),
        ],
    };

class HangmanScreen extends ConsumerStatefulWidget {
  const HangmanScreen({super.key, required this.source});
  final String source;
  @override
  ConsumerState<HangmanScreen> createState() => _HangmanScreenState();
}

class _HangmanScreenState extends ConsumerState<HangmanScreen> {
  static const _lives = 7;
  List<HangWord>? _words;
  HangWord? _w;
  final Set<String> _guessed = {};
  int _wrong = 0, _streak = 0, _hints = 3;
  bool _done = false;
  final _start = DateTime.now();
  int _solved = 0;

  late final AppController _ctrl;

  String get _pool => 'game.hangman.${widget.source}';
  bool get _library => widget.source == 'general' || widget.source == 'other';
  bool get _all => widget.source == 'all';
  String get _label => hangmanSources.firstWhere((s) => s.$1 == widget.source, orElse: () => hangmanSources.first).$2;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _load();
  }

  @override
  void dispose() {
    if (_solved > 0) {
      final ctrl = _ctrl, start = _start, n = _solved, label = _label;
      Future.microtask(() => ctrl.completeActivity(lang: Lang.en, skill: 'vocabulary', label: 'Game · Hangman · $label · $n words', start: start));
    }
    super.dispose();
  }

  Future<void> _load() async {
    var words = <HangWord>[];
    if (_all) words = [...builtInWords('dictionary'), ...builtInWords('vocab')];
    if (_library || _all) {
      final docs = await _libraryLessons(_all ? const ['general', 'other'] : [widget.source]);
      for (final d in docs) {
        for (final h in ((d['lesson'] as Map)['hangman'] as List? ?? const [])) {
          if (h is Map && h['answer'] is String && h['clue'] is String) {
            final a = cleanAnswer(h['answer'] as String);
            final clue = (h['clue'] as String).trim();
            if (a != null && clue.isNotEmpty && !clue.toUpperCase().contains(a)) words.add(HangWord(a, clue));
          }
        }
      }
    } else if (!_all) {
      words = builtInWords(widget.source);
    }
    final seenAnswers = <String>{};
    words = [for (final w in words) if (seenAnswers.add(w.answer)) w]..shuffle(Random());
    if (!mounted) return;
    setState(() => _words = words);
    if (words.isNotEmpty) _next();
  }

  void _next() {
    final seen = ref.read(appProvider).data.seen[_pool] ?? const [];
    final (picked, _) = pickFresh(_words!, seen, (w) => w.answer);
    setState(() {
      _w = picked.isEmpty ? _words![Random().nextInt(_words!.length)] : picked[Random().nextInt(min(3, picked.length))];
      _guessed.clear();
      _wrong = 0;
      _done = false;
    });
  }

  bool _isLetter(String c) => RegExp('[A-Z]').hasMatch(c);
  bool get _won => _w != null && _w!.answer.split('').where(_isLetter).every(_guessed.contains);

  void _guess(String c) {
    if (_done || _guessed.contains(c) || _w == null) return;
    setState(() {
      _guessed.add(c);
      if (!_w!.answer.contains(c)) _wrong++;
    });
    if (_won) {
      _end(true);
    } else if (_wrong >= _lives) {
      _end(false);
    }
  }

  void _hint() {
    if (_hints <= 0 || _done || _w == null) return;
    final missing = _w!.answer.split('').where((c) => _isLetter(c) && !_guessed.contains(c)).toSet().toList();
    if (missing.isEmpty) return;
    setState(() {
      _hints--;
      _guessed.add(missing[Random().nextInt(missing.length)]);
    });
    if (_won) _end(true);
  }

  void _end(bool won) {
    final ctrl = ref.read(appProvider.notifier);
    setState(() {
      _done = true;
      _streak = won ? _streak + 1 : 0;
      if (won) _solved++;
    });
    ctrl.markSeen(_pool, [_w!.answer]);
    final d = ctrl.data;
    for (final k in ['hangman.best', 'hangman.best.${widget.source}']) {
      if (_streak > (int.tryParse(d.drafts['game.$k'] ?? '') ?? 0)) ctrl.setDraft('game.$k', '$_streak');
    }
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    final w = _w;
    return Scaffold(
      backgroundColor: const Color(0xFF2B2D2F),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
            child: Row(children: [
              IconButton(onPressed: () => context.pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20)),
              Expanded(child: Text(_label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700))),
              _pill(Icons.local_fire_department_rounded, '$_streak', AppColors.amber),
              const SizedBox(width: 8),
              _pill(Icons.favorite_rounded, '×${_lives - _wrong}', const Color(0xFFFF5A5F)),
            ]),
          ),
          if (words == null) const Expanded(child: Center(child: CircularProgressIndicator(color: Colors.white))),
          if (words != null && words.isEmpty)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text(
                    _library
                        ? (Backend.signedIn
                            ? 'No words yet. When the administrator publishes ${widget.source == 'general' ? 'General Knowledge' : 'Others'} documents in Library Resources, their words appear here.'
                            : 'Sign in to play with words from Library Resources.')
                        : 'No words available.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4),
                  ),
                ),
              ),
            ),
          if (w != null) ...[
            SizedBox(
              height: 220,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  flex: 5,
                  child: CustomPaint(painter: _BridgePainter(lives: _lives, wrong: _wrong, won: _done && _won), child: const SizedBox.expand()),
                ),
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 16, 0),
                    child: SingleChildScrollView(
                      child: Text(w.clue, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.35, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 14,
                children: [
                  for (final c in w.answer.split(''))
                    if (c == ' ')
                      const SizedBox(width: 18)
                    else
                      SizedBox(
                        width: 26,
                        child: Column(children: [
                          Text(
                            !_isLetter(c) || _guessed.contains(c) || _done ? c : ' ',
                            style: TextStyle(
                              color: _done && !_guessed.contains(c) && _isLetter(c) ? const Color(0xFFFF8A80) : Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Container(height: 3, color: const Color(0xFF34C46E)),
                        ]),
                      ),
                ],
              ),
            ),
            if (_done)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(children: [
                  Text(_won ? 'Well done!' : 'The answer was ${w.answer}',
                      textAlign: TextAlign.center, style: TextStyle(color: _won ? const Color(0xFF34C46E) : const Color(0xFFFF8A80), fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  FilledButton.icon(onPressed: _next, icon: const Icon(Icons.arrow_forward_rounded), label: const Text('Next word')),
                ]),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.05,
                children: [
                  for (final c in 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''))
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: _done || _guessed.contains(c) ? null : () => _guess(c),
                      child: Center(
                        child: Text(
                          c,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            color: !_guessed.contains(c) ? Colors.white : (w.answer.contains(c) ? const Color(0xFF34C46E) : Colors.white24),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                _round(Icons.lightbulb_rounded, 'Hint ($_hints)', const Color(0xFFF5A623), _hints > 0 && !_done ? _hint : null),
                _round(Icons.skip_next_rounded, 'Skip', const Color(0xFF2F7BFF), () {
                  if (!_done) setState(() => _streak = 0);
                  _next();
                }),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _pill(IconData icon, String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [Icon(icon, color: c, size: 18), const SizedBox(width: 4), Text(t, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))]),
      );

  Widget _round(IconData icon, String label, Color c, VoidCallback? onTap) => Column(mainAxisSize: MainAxisSize.min, children: [
        Material(
          color: onTap == null ? Colors.white12 : c,
          shape: const CircleBorder(),
          child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 56, height: 56, child: Icon(icon, color: Colors.white, size: 28))),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
      ]);
}

/// Chalk-style stick figure on a plank bridge. Each wrong guess removes a
/// plank; when all are gone the figure falls.
class _BridgePainter extends CustomPainter {
  _BridgePainter({required this.lives, required this.wrong, required this.won});
  final int lives, wrong;
  final bool won;

  @override
  void paint(Canvas canvas, Size size) {
    final chalk = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final y = size.height * 0.78;
    final left = 12.0, right = size.width - 4;
    final w = (right - left) / lives;
    final remaining = lives - wrong;
    for (var i = 0; i < lives; i++) {
      final x = left + i * w;
      final gone = i >= remaining;
      final p = Paint()
        ..color = gone ? Colors.white12 : Colors.white
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke;
      canvas.drawRect(Rect.fromLTWH(x + 2, y, w - 4, 12), p);
      if (!gone) canvas.drawLine(Offset(x + w / 2, y + 2), Offset(x + w / 2, y + 10), p..strokeWidth = 1.5);
    }
    // Figure stands on the last remaining plank, or falls.
    final fallen = remaining <= 0;
    final fx = fallen ? left + w * 0.6 : left + w * (max(remaining, 1) - 0.5);
    final feet = fallen ? size.height + 30 : y - 2;
    canvas.save();
    if (fallen) {
      canvas.translate(fx, feet - 40);
      canvas.rotate(0.9);
      canvas.translate(-fx, -(feet - 40));
    }
    final head = Offset(fx, feet - 78);
    canvas.drawCircle(head, 13, Paint()..color = Colors.white);
    // cap
    canvas.drawArc(Rect.fromCircle(center: head.translate(0, -2), radius: 14), pi, pi, true, Paint()..color = const Color(0xFFE0442B));
    canvas.drawRect(Rect.fromLTWH(head.dx - 2, head.dy - 6, 20, 5), Paint()..color = const Color(0xFFE0442B));
    canvas.drawLine(head.translate(0, 13), Offset(fx, feet - 32), chalk);
    final arms = won ? -26.0 : 10.0;
    canvas.drawLine(Offset(fx, feet - 56), Offset(fx - 16, feet - 56 + arms), chalk);
    canvas.drawLine(Offset(fx, feet - 56), Offset(fx + 16, feet - 56 + arms), chalk);
    canvas.drawLine(Offset(fx, feet - 32), Offset(fx - 12, feet), chalk);
    canvas.drawLine(Offset(fx, feet - 32), Offset(fx + 12, feet), chalk);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BridgePainter old) => old.wrong != wrong || old.won != won;
}
