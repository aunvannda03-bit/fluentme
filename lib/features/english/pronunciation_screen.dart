import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';

/// A pronunciation topic: explanation and practice words/phrases.
class PronTopic {
  const PronTopic(this.title, this.icon, this.explain, this.examples, {this.pairs = const []});
  final String title;
  final IconData icon;
  final String explain;

  /// (text, hint)
  final List<(String, String)> examples;

  /// Minimal pairs: words that differ by one sound.
  final List<(String, String)> pairs;
}

const pronTopics = [
  PronTopic('Final consonants', Icons.last_page_rounded,
      'Khmer speakers often soften or drop the last sound of English words. In English the final consonant changes the meaning: "five" and "fine", "rice" and "right". '
          'Finish every word clearly, especially -s, -t, -d, -k and -l.\n\n'
          'Past tense -ed: /t/ after voiceless sounds (worked), /d/ after voiced sounds (played), /ɪd/ after t or d (wanted).',
      [('worked /wɜːkt/', 'end with a clear t'), ('played /pleɪd/', 'end with d'), ('wanted /ˈwɒntɪd/', 'extra syllable'), ('tables /ˈteɪblz/', 's sounds like z'), ('the policy was adopted', 'finish -ed')],
      pairs: [('five', 'fine'), ('rice', 'right'), ('bag', 'back'), ('feel', 'fee')]),
  PronTopic('The "th" sounds /θ/ and /ð/', Icons.sentiment_satisfied_rounded,
      'Put the tip of your tongue lightly between your teeth and blow air. /θ/ is voiceless (think), /ð/ is voiced: your throat vibrates (this). '
          'Avoid replacing them with t, d or s.',
      [('think /θɪŋk/', 'tongue between teeth'), ('three /θriː/', ''), ('this /ðɪs/', 'voiced'), ('mother /ˈmʌðə/', ''), ('thank you for the third report', '')],
      pairs: [('think', 'sink'), ('three', 'tree'), ('they', 'day'), ('thought', 'taught')]),
  PronTopic('/v/, /w/ and /f/', Icons.record_voice_over_rounded,
      '/v/: top teeth touch the bottom lip and your voice vibrates. /w/: round your lips, no teeth. /f/: like /v/ but with no voice.',
      [('very /ˈveri/', 'teeth on lip'), ('west /west/', 'round lips'), ('village /ˈvɪlɪdʒ/', ''), ('we value your views', '')],
      pairs: [('vine', 'wine'), ('vest', 'west'), ('fan', 'van'), ('ferry', 'very')]),
  PronTopic('Consonant clusters', Icons.link_rounded,
      'English often has two or three consonants together. Do not add a vowel between them ("sa-treet") or drop one ("mon" for "months").',
      [('street /striːt/', 'str together'), ('spring /sprɪŋ/', ''), ('months /mʌnθs/', 'nθs'), ('asked /ɑːskt/', 'skt'), ('strengths', 'ŋkθs')]),
  PronTopic('Short and long vowels', Icons.straighten_rounded,
      'Vowel length changes meaning. Long vowels (marked ː) are held longer and are often tenser. British English uses a long /ɑː/ in words like "bath" and "can\'t".',
      [('sheep /ʃiːp/', 'long'), ('ship /ʃɪp/', 'short'), ('fool /fuːl/', 'long'), ('full /fʊl/', 'short'), ('cart /kɑːt/', 'British: no r')],
      pairs: [('sheep', 'ship'), ('leave', 'live'), ('fool', 'full'), ('cart', 'cut')]),
  PronTopic('Word stress', Icons.equalizer_rounded,
      'In every word of two or more syllables, one syllable is stronger: louder, longer and higher. Wrong stress can make a word hard to recognise.\n\n'
          'Same word family, different stress: PHOtograph, phoTOgraphy, photoGRAPHic.\nNoun vs verb: a REcord / to reCORD; a PREsent / to preSENT.',
      [('diplomacy /dɪˈpləʊməsi/', 'di-PLO-ma-cy'), ('diplomatic /ˌdɪpləˈmætɪk/', 'dip-lo-MA-tic'), ('economy /ɪˈkɒnəmi/', 'e-CO-no-my'), ('economic /ˌiːkəˈnɒmɪk/', 'e-co-NO-mic'), ('to present a report', 'pre-SENT (verb)')]),
  PronTopic('Weak forms and the schwa /ə/', Icons.compress_rounded,
      'Small grammar words are usually weak in normal speech: to /tə/, of /əv/, and /ən/, can /kən/, for /fə/. The schwa /ə/ is the most common English vowel. '
          'Stress the important words and say the small words quickly.',
      [('a cup of tea /ə ˈkʌp əv ˈtiː/', ''), ('I want to go /aɪ ˈwɒnt tə ˈɡəʊ/', ''), ('fish and chips /ˈfɪʃ ən ˈtʃɪps/', ''), ('we can help /wi kən ˈhelp/', 'weak can')]),
  PronTopic('Linking and connected speech', Icons.timeline_rounded,
      'Native speakers join words. A final consonant links to a following vowel: "turn it off" → tur-ni-toff. '
          'In British English the letter r is silent at the end of a word (car /kɑː/) but is pronounced when the next word starts with a vowel: "far away" /fɑːr əˈweɪ/.',
      [('turn it off', 'tur-ni-toff'), ('an apple', 'a-napple'), ('far away', 'linking r'), ('Member States agreed', 'non-rhotic: no r in "Member"')]),
  PronTopic('Intonation', Icons.show_chart_rounded,
      'Falling intonation for statements and wh-questions (Where do you work? ↘). Rising for yes/no questions (Are you ready? ↗). '
          'A fall-rise sounds polite and tentative, useful in diplomacy: "Perhaps we could look at this again ↘↗".',
      [('Where do you work?', 'fall'), ('Are you ready?', 'rise'), ('Perhaps we could look at this again.', 'polite fall-rise'), ('Thank you, Chair.', 'fall')]),
];

/// English pronunciation: a guide (learn) and a reading test with AI coaching.
class PronunciationScreen extends ConsumerStatefulWidget {
  const PronunciationScreen({super.key});
  @override
  ConsumerState<PronunciationScreen> createState() => _PronunciationScreenState();
}

class _PronunciationScreenState extends ConsumerState<PronunciationScreen> {
  bool _test = false;

  @override
  Widget build(BuildContext context) => PremiumPage(
        title: 'English Pronunciation',
        subtitle: 'British English sounds, stress and intonation',
        header: Row(children: [
          _tab('Learn', !_test, () => setState(() => _test = false)),
          const SizedBox(width: 10),
          _tab('Test', _test, () => setState(() => _test = true)),
          const SizedBox(width: 8),
        ]),
        children: [_test ? const _ReadingTest() : const _Guide()],
      );

  Widget _tab(String label, bool on, VoidCallback tap) => Expanded(
        child: GestureDetector(
          onTap: tap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              gradient: on ? Premium.button : null,
              color: on ? null : Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}

class _Guide extends ConsumerStatefulWidget {
  const _Guide();
  @override
  ConsumerState<_Guide> createState() => _GuideState();
}

class _GuideState extends ConsumerState<_Guide> {
  late final SpeechService _speech;
  String? _key;
  final Map<String, String> _heard = {};

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechProvider);
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  static String _plain(String s) => s.replaceAll(RegExp(r'/[^/]*/'), '').trim();

  Future<void> _try(String key) async {
    if (_key == key) {
      final t = await _speech.stop();
      setState(() {
        _key = null;
        _heard[key] = t;
      });
      return;
    }
    if (_key != null) await _speech.stop();
    final ok = await _speech.start(Lang.en, (t) {
      if (mounted) setState(() => _heard[key] = t);
    }, accent: 'en-GB');
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available on this phone.');
      return;
    }
    setState(() {
      _key = key;
      _heard[key] = '';
    });
  }

  Widget _practice(String key, String text, String hint) {
    final target = _plain(text);
    final heard = _heard[key];
    final ok = heard != null && heard.isNotEmpty && _words(heard).toSet().containsAll(_words(target));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (hint.isNotEmpty) Text(hint, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
            if (heard != null && heard.isNotEmpty)
              Text(_key == key ? 'Heard: $heard' : (ok ? '✓ Recognised: "$heard"' : 'Heard: "$heard" · try again'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: ok ? AppColors.success : AppColors.amber)),
          ]),
        ),
        SpeakButton(target, Lang.en, size: 36, accent: 'en-GB'),
        IconButton(
          icon: Icon(_key == key ? Icons.stop_circle_rounded : Icons.mic_rounded, color: _key == key ? AppColors.error : AppColors.blue),
          onPressed: () => _try(key),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Tap the speaker to hear British English, then the microphone to say it. Speech recognition is a rough guide, not a pronunciation score.',
            style: TextStyle(fontSize: 12.5, color: mutedText(context))),
        const SizedBox(height: 10),
        for (final (ti, t) in pronTopics.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: CircleAvatar(backgroundColor: AppColors.blue.withValues(alpha: 0.12), child: Icon(t.icon, color: AppColors.blue)),
                  title: Text('${ti + 1}. ${t.title}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 8, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.explain, style: const TextStyle(height: 1.45)),
                    const SizedBox(height: 10),
                    const Text('Practise', style: TextStyle(fontWeight: FontWeight.w800)),
                    for (final (ei, (text, hint)) in t.examples.indexed) _practice('t$ti-e$ei', text, hint),
                    if (t.pairs.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      const Text('Minimal pairs: hear the difference', style: TextStyle(fontWeight: FontWeight.w800)),
                      for (final (pi, (a, b)) in t.pairs.indexed)
                        Row(children: [
                          Expanded(child: _practice('t$ti-p$pi-a', a, '')),
                          const SizedBox(width: 4),
                          Expanded(child: _practice('t$ti-p$pi-b', b, '')),
                        ]),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ]);
}

List<String> _words(String s) => [
      for (final w in s.toLowerCase().replaceAll(RegExp(r"[^a-z0-9'\s-]"), ' ').split(RegExp(r'\s+')))
        if (w.isNotEmpty) w.replaceAll(RegExp(r"^'+|'+$"), ''),
    ];

/// Which target words were recognised, using a longest-common-subsequence
/// alignment between the target text and the transcript.
List<bool> alignWords(List<String> target, List<String> heard) {
  final n = target.length, m = heard.length;
  final dp = List.generate(n + 1, (_) => List.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      dp[i][j] = target[i] == heard[j] ? dp[i + 1][j + 1] + 1 : (dp[i + 1][j] > dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
    }
  }
  final hit = List.filled(n, false);
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (target[i] == heard[j]) {
      hit[i] = true;
      i++;
      j++;
    } else if (dp[i + 1][j] >= dp[i][j + 1]) {
      i++;
    } else {
      j++;
    }
  }
  return hit;
}

class _ReadingTest extends ConsumerStatefulWidget {
  const _ReadingTest();
  @override
  ConsumerState<_ReadingTest> createState() => _ReadingTestState();
}

class _ReadingTestState extends ConsumerState<_ReadingTest> {
  late final SpeechService _speech;
  late final AppController _ctrl;
  final _paste = TextEditingController();
  bool _own = false;
  String _topic = 'diplomacy';
  String? _text;
  List<String> _focus = const [];
  bool _listening = false;
  String _heard = '';
  List<bool>? _hits;
  Map<String, dynamic>? _coach;
  bool _busy = false;
  final _start = DateTime.now();

  @override
  void initState() {
    super.initState();
    _speech = ref.read(speechProvider);
    _ctrl = ref.read(appProvider.notifier);
  }

  @override
  void dispose() {
    _speech.stop();
    _paste.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() {
      _busy = true;
      _reset();
    });
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.pronunciationText,
        {'topic': _topic, 'en_level': _ctrl.data.profile.enLevel, 'recent': [for (final w in (_ctrl.data.seen['pron.missed'] ?? const <String>[]).reversed.take(12)) w]},
        validate: (j) => j['paragraph'] is String && (j['paragraph'] as String).length > 80,
      );
      if (!mounted) return;
      setState(() {
        _text = (r['paragraph'] as String).trim();
        _focus = [for (final f in (r['focus'] as List? ?? const [])) '$f'];
      });
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _reset() {
    _heard = '';
    _hits = null;
    _coach = null;
  }

  void _useOwn() {
    final t = _paste.text.trim();
    if (_words(t).length < 5) {
      showMessage(context, 'Paste at least one full sentence.');
      return;
    }
    setState(() {
      _text = t.length > 1500 ? t.substring(0, 1500) : t;
      _focus = const [];
      _reset();
    });
  }

  Future<void> _record() async {
    if (_listening) {
      final heard = await _speech.stop();
      final target = _words(_text!);
      setState(() {
        _listening = false;
        _heard = heard;
        _hits = alignWords(target, _words(heard));
      });
      final missed = [for (var i = 0; i < target.length; i++) if (!_hits![i]) target[i]];
      if (missed.isNotEmpty) _ctrl.markSeen('pron.missed', missed.take(10).toList());
      return;
    }
    final ok = await _speech.start(Lang.en, (t) {
      if (mounted) setState(() => _heard = t);
    }, accent: 'en-GB');
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available on this phone.');
      return;
    }
    setState(() {
      _listening = true;
      _heard = '';
      _hits = null;
      _coach = null;
    });
  }

  Future<void> _coachMe() async {
    final target = _words(_text!);
    final missed = [for (var i = 0; i < target.length; i++) if (!_hits![i]) target[i]];
    setState(() => _busy = true);
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.pronunciationCheck,
        {'target': _text, 'heard': _heard, 'missed': missed.take(40).toList(), 'accent': 'British English'},
        validate: (j) => j['summary'] is String,
      );
      if (!mounted) return;
      setState(() => _coach = r);
      final pct = target.isEmpty ? 0 : 100 * _hits!.where((h) => h).length / target.length;
      _ctrl.completeActivity(lang: Lang.en, skill: 'speaking', label: 'Pronunciation test', start: _start, score: pct.roundToDouble(), max: 100, source: ScoreSource.objective);
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final text = _text;
    final target = text == null ? const <String>[] : _words(text);
    final pct = _hits == null || target.isEmpty ? null : (100 * _hits!.where((h) => h).length / target.length).round();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: ChoiceChip(label: const Text('AI paragraph'), selected: !_own, onSelected: (_) => setState(() => _own = false))),
            const SizedBox(width: 8),
            Expanded(child: ChoiceChip(label: const Text('Paste my text'), selected: _own, onSelected: (_) => setState(() => _own = true))),
          ]),
          const SizedBox(height: 10),
          if (!_own) ...[
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final (id, l) in const [('diplomacy', 'Diplomacy'), ('ielts', 'IELTS'), ('everyday', 'Everyday'), ('trade', 'Trade'), ('sounds', 'My problem sounds')])
                ChoiceChip(label: Text(l), selected: _topic == id, onSelected: (_) => setState(() => _topic = id)),
            ]),
            const SizedBox(height: 10),
            if (!ai.available)
              AiUnavailableCard(ai.unavailableReason ?? '')
            else
              FilledButton.icon(onPressed: _busy ? null : _generate, icon: const Icon(Icons.auto_awesome_rounded), label: Text(_busy && text == null ? 'Writing…' : 'Make a paragraph for me')),
          ] else ...[
            TextField(controller: _paste, minLines: 3, maxLines: 8, decoration: const InputDecoration(hintText: 'Paste a paragraph you want to practise reading aloud')),
            const SizedBox(height: 8),
            FilledButton(onPressed: _useOwn, child: const Text('Use this text')),
          ],
        ]),
      ),
      if (text != null) ...[
        const SectionTitle('Read this aloud'),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_hits == null)
              Text(text, style: const TextStyle(fontSize: 17, height: 1.6))
            else
              Wrap(children: [
                for (var i = 0; i < target.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 5, bottom: 4),
                    child: Text(target[i],
                        style: TextStyle(
                          fontSize: 17,
                          height: 1.5,
                          color: _hits![i] ? null : AppColors.error,
                          fontWeight: _hits![i] ? FontWeight.w400 : FontWeight.w800,
                          decoration: _hits![i] ? null : TextDecoration.underline,
                        )),
                  ),
              ]),
            if (_focus.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Focus: ${_focus.join(' · ')}', style: TextStyle(color: mutedText(context), fontSize: 13)),
            ],
            const SizedBox(height: 12),
            Row(children: [
              SpeakButton(text, Lang.en, size: 46, accent: 'en-GB'),
              const SizedBox(width: 8),
              Text('Model', style: TextStyle(color: mutedText(context))),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _listening ? AppColors.error : null),
                onPressed: _record,
                icon: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded),
                label: Text(_listening ? 'Stop' : (_hits == null ? 'Start reading' : 'Try again')),
              ),
            ]),
            if (_listening || _heard.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Your phone heard: $_heard', style: TextStyle(fontSize: 13, color: mutedText(context))),
            ],
          ]),
        ),
        if (pct != null) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('$pct%', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                const SizedBox(width: 10),
                const Expanded(child: Text('of words recognised by speech recognition')),
              ]),
              Text('Red words were not recognised. This is a guide from your phone\'s speech recognition, not an official pronunciation score.',
                  style: TextStyle(fontSize: 12, color: mutedText(context))),
              const SizedBox(height: 10),
              if (ai.available)
                GradientButton(label: _busy ? 'Coaching…' : 'Get AI coaching', icon: Icons.school_rounded, onPressed: _busy ? null : _coachMe),
            ]),
          ),
        ],
        if (_coach != null) ..._coachView(_coach!),
      ],
    ]);
  }

  List<Widget> _coachView(Map<String, dynamic> r) => [
        const SectionTitle('Your coaching'),
        AppCard(child: Text('${r['summary']}', style: const TextStyle(height: 1.45))),
        for (final it in (r['issues'] as List? ?? const []))
          if (it is Map)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text('${it['word']}  ${it['ipa'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                    SpeakButton('${it['word']}', Lang.en, size: 34, accent: 'en-GB'),
                  ]),
                  if (it['issue'] != null) Text('${it['issue']}', style: const TextStyle(color: AppColors.amber, fontWeight: FontWeight.w600)),
                  if (it['tip'] != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text('${it['tip']}', style: const TextStyle(height: 1.4))),
                  if (it['practice'] is List)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final p in it['practice'] as List) ActionChip(avatar: const Icon(Icons.volume_up_rounded, size: 16), label: Text('$p'), onPressed: () => ref.read(ttsProvider).speak('$p', Lang.en)),
                      ]),
                    ),
                ]),
              ),
            ),
        if (r['drills'] is List && (r['drills'] as List).isNotEmpty) ...[
          const SectionTitle('Practice sentences'),
          for (final d in r['drills'] as List)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                child: Row(children: [
                  Expanded(child: Text('$d')),
                  SpeakButton('$d', Lang.en, size: 34, accent: 'en-GB'),
                  IconButton(
                    tooltip: 'Read this one',
                    icon: const Icon(Icons.mic_rounded, color: AppColors.blue),
                    onPressed: () => setState(() {
                      _text = '$d';
                      _focus = const [];
                      _reset();
                    }),
                  ),
                ]),
              ),
            ),
        ],
        const SizedBox(height: 6),
        Text('Coaching is based on what speech recognition heard, so it is a guide rather than a precise analysis of your sounds.',
            style: TextStyle(fontSize: 12, color: mutedText(context))),
      ];
}
