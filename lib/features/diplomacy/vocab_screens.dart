import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/diplomacy_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import 'diplomacy_hub.dart';

List<DipTerm> termsFor(String? cat) => cat == null ? dipTerms : [for (final t in dipTerms) if (t.cat.name == cat) t];

/// Technical Vocabulary Builder (also used for UN and Trade sections).
class DipVocabScreen extends ConsumerStatefulWidget {
  const DipVocabScreen({super.key, this.cat});
  final String? cat;
  @override
  ConsumerState<DipVocabScreen> createState() => _DipVocabScreenState();
}

class _DipVocabScreenState extends ConsumerState<DipVocabScreen> {
  String? _cat;
  String _q = '';

  @override
  void initState() {
    super.initState();
    _cat = widget.cat;
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider).data;
    final seen = {...?d.seen['dip.terms']};
    final saved = {for (final w in d.en.custom) w.word};
    final q = _q.trim().toLowerCase();
    // A search looks across every field (Diplomacy, UN, Geopolitics, Trade,
    // Policy) and merges the results into one list, best matches first.
    int score(DipTerm t) {
      if (q.isEmpty) return 1;
      if (t.term.toLowerCase() == q) return 100;
      if (t.term.toLowerCase().startsWith(q)) return 80;
      if (t.term.toLowerCase().contains(q)) return 60;
      if (t.km.contains(_q.trim())) return 50;
      if ([...t.syn, ...t.coll, ...t.related].any((x) => x.toLowerCase().contains(q))) return 40;
      if (t.def.toLowerCase().contains(q) || t.context.toLowerCase().contains(q)) return 30;
      if (t.examples.any((e) => e.toLowerCase().contains(q))) return 10;
      return 0;
    }

    final pool = q.isEmpty ? termsFor(_cat) : dipTerms;
    final list = [for (final t in pool) if (score(t) > 0) t]..sort((a, b) => score(b).compareTo(score(a)));
    final cat = _cat == null ? null : DipCat.values.byName(_cat!);
    final tutor = switch (_cat) { 'un' => 'un', 'trade' => 'trade', 'geopolitics' => 'geopolitics', 'policy' => 'policy', _ => 'diplomatic' };
    return PremiumPage(
      title: switch (_cat) {
        'un' => 'UN Terminology',
        'trade' => 'Trade & Economic Diplomacy',
        _ => 'Technical Vocabulary',
      },
      subtitle: cat == null ? 'Diplomacy · UN · Geopolitics · Trade · Policy' : cat.label,
      header: TextField(
        onChanged: (v) => setState(() => _q = v),
        decoration: InputDecoration(
          hintText: 'Search all terms, meanings or Khmer',
          prefixIcon: const Icon(Icons.search_rounded),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
      children: [
        SizedBox(
          height: 42,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(label: const Text('All'), selected: _cat == null, onSelected: (_) => setState(() => _cat = null)),
            ),
            for (final c in DipCat.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  avatar: Icon(c.icon, size: 16),
                  label: Text(c.label),
                  selected: _cat == c.name,
                  onSelected: (_) => setState(() => _cat = c.name),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        AppCard(
          onTap: () => context.push('/fluency?topic=$tutor'),
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            const Icon(Icons.smart_toy_rounded, color: AppColors.blue),
            const SizedBox(width: 10),
            Expanded(child: Text('Practise these terms with the ${teacherRoleNames[tutor]}', style: const TextStyle(fontWeight: FontWeight.w600))),
            const Icon(Icons.chevron_right_rounded),
          ]),
        ),
        const SizedBox(height: 10),
        if (q.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 4),
            child: Text('${list.length} result${list.length == 1 ? '' : 's'} from all fields for "${_q.trim()}"',
                style: TextStyle(fontWeight: FontWeight.w700, color: mutedText(context))),
          ),
        if (list.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text('No terms match "$_q".', textAlign: TextAlign.center)),
        for (final t in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => context.push('/diplomacy/term?t=${Uri.encodeComponent(t.term)}${_cat == null || q.isNotEmpty ? '' : '&cat=$_cat'}'),
              child: Row(children: [
                Container(width: 6, height: 40, decoration: BoxDecoration(color: t.cat.color, borderRadius: BorderRadius.circular(4))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(t.term, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
                      const SizedBox(width: 6),
                      Text(t.ipa, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                    ]),
                    Text(q.isEmpty ? t.km : '${t.cat.label} · ${t.km}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: mutedText(context))),
                  ]),
                ),
                const SizedBox(width: 8),
                TagPill(t.cefr, color: t.cat.color, filled: false),
                if (saved.contains(t.term)) const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.bookmark_rounded, color: AppColors.amber, size: 20)),
                if (seen.contains(t.term) && !saved.contains(t.term))
                  Padding(padding: const EdgeInsets.only(left: 6), child: Icon(Icons.check_rounded, color: mutedText(context), size: 18)),
              ]),
            ),
          ),
      ],
    );
  }
}

/// One technical term, as on the "Vocabulary" mockup card, with practice.
class TermScreen extends ConsumerStatefulWidget {
  const TermScreen({super.key, required this.term, this.cat});
  final String term;
  final String? cat;
  @override
  ConsumerState<TermScreen> createState() => _TermScreenState();
}

class _TermScreenState extends ConsumerState<TermScreen> {
  late List<DipTerm> _list;
  late int _i;
  final _start = DateTime.now();
  final _viewed = <String>{};
  late final AppController _ctrl;
  late final SpeechService _speech;
  bool _listening = false;
  String _heard = '';
  final _sentence = TextEditingController();
  Map<String, dynamic>? _check;
  List<Map<String, dynamic>>? _quiz;
  bool _busy = false;

  DipTerm get _t => _list[_i];

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _speech = ref.read(speechProvider);
    _list = termsFor(widget.cat);
    _i = _list.indexWhere((t) => t.term == widget.term);
    if (_i < 0) {
      _list = dipTerms;
      _i = _list.indexWhere((t) => t.term == widget.term).clamp(0, _list.length - 1);
    }
    _visit();
  }

  void _visit() {
    _viewed.add(_t.term);
    final t = _t.term;
    Future.microtask(() => _ctrl.markSeen('dip.terms', [t]));
  }

  @override
  void dispose() {
    _speech.stop();
    _sentence.dispose();
    if (_viewed.length >= 3) {
      final ctrl = _ctrl, start = _start, n = _viewed.length;
      Future.microtask(() => ctrl.completeActivity(planKey: 'en-dip-vocab', lang: Lang.en, skill: 'vocabulary', label: '$dipLabel · Vocabulary · $n terms', start: start));
    }
    super.dispose();
  }

  void _go(int delta) {
    _speech.stop();
    setState(() {
      _i = (_i + delta) % _list.length;
      _listening = false;
      _heard = '';
      _check = null;
      _quiz = null;
      _sentence.clear();
    });
    _visit();
  }

  void _open(String term) {
    final j = dipTerms.indexWhere((t) => t.term.toLowerCase() == term.toLowerCase());
    if (j < 0) return;
    setState(() {
      _list = dipTerms;
      _i = j;
      _heard = '';
      _check = null;
      _quiz = null;
    });
    _visit();
  }

  void _save() {
    final t = _t;
    final ok = _ctrl.addCustomWord(Lang.en, CustomWord(word: t.term, meaning: '${t.def} (${t.km})', example: t.examples.first));
    showMessage(context, ok ? 'Saved to your English flashcards for spaced repetition.' : 'Already in your flashcards.');
  }

  Future<void> _listenRepeat() async {
    if (_listening) {
      final text = await _speech.stop();
      setState(() {
        _listening = false;
        _heard = text;
      });
      return;
    }
    final accent = ref.read(appProvider).data.profile.accent;
    final ok = await _speech.start(Lang.en, (text) {
      if (mounted) setState(() => _heard = text);
    }, accent: accent);
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available on this phone.');
      return;
    }
    setState(() {
      _listening = true;
      _heard = '';
    });
  }

  Future<void> _ai({String? sentence}) async {
    setState(() => _busy = true);
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.termPractice,
        {'term': _t.term, 'definition': _t.def, 'sentence': ?sentence},
        validate: (j) => sentence != null ? j['feedback'] is String : cleanQuestions(j['questions']).length >= 3,
      );
      if (!mounted) return;
      setState(() {
        if (sentence != null) {
          _check = r;
        } else {
          _quiz = cleanQuestions(r['questions']);
        }
      });
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    final dark = isDark(context);
    final saved = ref.watch(appProvider.select((s) => s.data.en.custom.any((w) => w.word == t.term)));
    final ai = ref.watch(aiServiceProvider);
    final heardOk = _heard.toLowerCase().contains(t.term.toLowerCase());
    Widget section(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(top: 14),
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              child,
            ]),
          ),
        );
    Widget chips(List<String> items, {bool link = false}) => Wrap(spacing: 6, runSpacing: 6, children: [
          for (final s in items)
            ActionChip(
              label: Text(s),
              onPressed: link && dipTerms.any((x) => x.term.toLowerCase() == s.toLowerCase()) ? () => _open(s) : null,
            ),
        ]);

    return PremiumPage(
      title: 'Vocabulary',
      subtitle: '${_i + 1} of ${_list.length}',
      children: [
        Container(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF142039) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: const Color(0xFF0E2A5E).withValues(alpha: 0.08), blurRadius: 18, offset: const Offset(0, 6))],
          ),
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(children: [
            Align(alignment: Alignment.topRight, child: SpeakButton(t.term, Lang.en, size: 44, filled: true, accent: 'en-GB')),
            Text(t.term, textAlign: TextAlign.center, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, height: 1.1)),
            const SizedBox(height: 4),
            Text('${t.ipa}  ·  ${t.pos}', style: TextStyle(fontSize: 15, color: mutedText(context))),
            const SizedBox(height: 10),
            TagPill('${t.cefr} · ${t.cat.label}', color: t.cat.color),
            const SizedBox(height: 14),
            Text(t.def, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17.5, height: 1.35)),
            const SizedBox(height: 10),
            Text(t.km, textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: AppColors.navyLight)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.blue.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(16)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.format_quote_rounded, color: AppColors.blue),
                const SizedBox(width: 6),
                Expanded(child: Text(t.examples.first, style: const TextStyle(fontStyle: FontStyle.italic, height: 1.35))),
                SpeakButton(t.examples.first, Lang.en, size: 32, accent: 'en-GB'),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: saved ? null : _save,
                  icon: Icon(saved ? Icons.bookmark_added_rounded : Icons.star_rounded, color: AppColors.amber),
                  label: Text(saved ? 'Saved' : 'Save'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: OutlinedButton.icon(onPressed: () => _go(1), icon: const Icon(Icons.redo_rounded), label: const Text('Next'))),
            ]),
          ]),
        ),
        if (t.related.isNotEmpty) section('Related words', chips(t.related, link: true)),
        section('Formal diplomatic context', Text(t.context, style: const TextStyle(height: 1.4))),
        section(
          'Example sentences',
          Column(children: [
            for (final e in t.examples)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [Expanded(child: Text(e, style: const TextStyle(height: 1.35))), SpeakButton(e, Lang.en, size: 32, accent: 'en-GB')]),
              ),
            Align(alignment: Alignment.centerLeft, child: Text('Examples written for FluentMe practice, not quotations from official documents.', style: TextStyle(fontSize: 11.5, color: mutedText(context)))),
          ]),
        ),
        if (t.coll.isNotEmpty) section('Collocations', chips(t.coll)),
        if (t.syn.isNotEmpty || t.ant.isNotEmpty)
          section(
            'Synonyms and antonyms',
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (t.syn.isNotEmpty) Text('Similar: ${t.syn.join(', ')}'),
              if (t.ant.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Opposite: ${t.ant.join(', ')}')),
            ]),
          ),
        if (t.mistake.isNotEmpty)
          section('Common mistake', Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.amber, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(t.mistake, style: const TextStyle(height: 1.4))),
          ])),
        section(
          'Listen and repeat',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Tap the speaker to hear British pronunciation, then tap the microphone and say the term.', style: TextStyle(color: mutedText(context), fontSize: 13)),
            const SizedBox(height: 8),
            Row(children: [
              SpeakButton(t.term, Lang.en, size: 44, accent: 'en-GB'),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _listenRepeat,
                icon: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded),
                label: Text(_listening ? 'Stop' : 'Say it'),
              ),
            ]),
            if (_heard.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Your phone heard: "$_heard"'),
              if (!_listening)
                Text(heardOk ? 'Recognised clearly.' : 'Not recognised as "${t.term}". Listen again and try once more.',
                    style: TextStyle(color: heardOk ? AppColors.success : AppColors.amber, fontWeight: FontWeight.w700)),
              Text('Speech recognition is a rough guide, not a pronunciation score.', style: TextStyle(fontSize: 11.5, color: mutedText(context))),
            ],
          ]),
        ),
        section(
          'Use it in a sentence',
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(controller: _sentence, onChanged: (_) => setState(() {}), minLines: 2, maxLines: 4, decoration: InputDecoration(hintText: 'Write a formal sentence with "${t.term}"')),
            const SizedBox(height: 8),
            if (!ai.available)
              AiUnavailableCard(ai.unavailableReason ?? '')
            else
              FilledButton(
                onPressed: _busy || _sentence.text.trim().length < 6 ? null : () => _ai(sentence: _sentence.text.trim()),
                child: const Text('Check with AI'),
              ),
            if (_check != null) ...[
              const SizedBox(height: 8),
              Text(_check!['ok'] == true ? 'Good use of the term.' : 'Needs work.',
                  style: TextStyle(fontWeight: FontWeight.w800, color: _check!['ok'] == true ? AppColors.success : AppColors.amber)),
              Text('${_check!['feedback']}', style: const TextStyle(height: 1.4)),
              if (_check!['improved'] is String) Padding(padding: const EdgeInsets.only(top: 6), child: Text('Better: ${_check!['improved']}', style: const TextStyle(fontWeight: FontWeight.w600))),
            ],
          ]),
        ),
        section(
          'AI practice quiz',
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_quiz == null)
              OutlinedButton.icon(
                onPressed: !ai.available || _busy ? null : () => _ai(),
                icon: const Icon(Icons.auto_awesome_rounded),
                label: Text(_busy ? 'Preparing…' : 'Make 3 personalised questions'),
              )
            else
              QuizBlock(
                questions: _quiz!,
                onFinished: (s, m) => _ctrl.completeActivity(lang: Lang.en, skill: 'vocabulary', label: '$dipLabel · Vocabulary · ${t.term} quiz', start: _start, score: s.toDouble(), max: m.toDouble(), source: ScoreSource.objective),
              ),
          ]),
        ),
        const SizedBox(height: 14),
        Text('Learner definition written for FluentMe, not an official definition.', style: TextStyle(fontSize: 12, color: mutedText(context))),
        TextButton.icon(
          onPressed: () => launchUrl(Uri.parse(t.cat.reference.$2), mode: LaunchMode.externalApplication),
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: Text('Check official terminology: ${t.cat.reference.$1}'),
        ),
        Row(children: [
          TextButton.icon(onPressed: () => _go(-1), icon: const Icon(Icons.chevron_left_rounded), label: const Text('Previous')),
          const Spacer(),
          TextButton.icon(onPressed: () => context.push('/flashcards/en'), icon: const Icon(Icons.style_rounded), label: const Text('Flashcards')),
        ]),
      ],
    );
  }
}
