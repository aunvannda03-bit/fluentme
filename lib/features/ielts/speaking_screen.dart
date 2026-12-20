import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../core/utils/ielts.dart';
import '../../data/app_controller.dart';
import '../../data/content/english_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';

class SpeakingScreen extends StatelessWidget {
  const SpeakingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('IELTS Speaking'),
          actions: const [Padding(padding: EdgeInsets.only(right: 14), child: _IeltsBadge())],
        ),
        body: const SpeakingView(),
      );
}

class _IeltsBadge extends StatelessWidget {
  const _IeltsBadge();
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: AppColors.chinese, borderRadius: BorderRadius.circular(6)),
        child: const Text('IELTS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
      );
}

class _SpeakingQ {
  const _SpeakingQ(this.part, this.text, [this.cue]);
  final int part;
  final String text;
  final CueCard? cue;
  String get spoken => cue == null ? text : '${cue!.topic} You should say: ${cue!.points.join(', ')}.';
}

/// Three-part speaking practice. Reused by the mock test.
class SpeakingView extends ConsumerStatefulWidget {
  const SpeakingView({super.key, this.onFinished});
  final void Function(double? band, List<String> strengths, List<String> weaknesses)? onFinished;
  @override
  ConsumerState<SpeakingView> createState() => _SpeakingViewState();
}

class _SpeakingViewState extends ConsumerState<SpeakingView> {
  late final List<_SpeakingQ> _qs;
  late final List<TextEditingController> _answers;
  int _i = 0;
  int _elapsed = 0;
  int _prep = 60, _talk = 120;
  bool _prepping = false;
  bool _listening = false;
  bool _finished = false;
  bool _busy = false;
  String? _error;
  Map<String, dynamic>? _result;
  double? _band;
  Timer? _clock;
  String _base = '';
  final _start = DateTime.now();
  late final TtsService _tts;
  late final SpeechService _speech;
  late final AppController _ctrl;

  @override
  void initState() {
    super.initState();
    _tts = ref.read(ttsProvider);
    _speech = ref.read(speechProvider);
    _ctrl = ref.read(appProvider.notifier);
    final r = math.Random();
    final p1 = [...speakingPart1]..shuffle(r);
    final p3 = [...speakingPart3]..shuffle(r);
    final cue = speakingPart2[r.nextInt(speakingPart2.length)];
    _qs = [
      for (final q in p1.take(3)) _SpeakingQ(1, q),
      _SpeakingQ(2, cue.topic, cue),
      for (final q in p3.take(2)) _SpeakingQ(3, q),
    ];
    _answers = [for (final _ in _qs) TextEditingController()];
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    WidgetsBinding.instance.addPostFrameCallback((_) => _ask());
  }

  @override
  void dispose() {
    _clock?.cancel();
    _tts.stop();
    _speech.stop();
    for (final c in _answers) {
      c.dispose();
    }
    super.dispose();
  }

  _SpeakingQ get _q => _qs[_i];

  void _tick() {
    if (!mounted || _finished) return;
    setState(() {
      _elapsed++;
      if (_q.part == 2) {
        if (_prepping) {
          _prep--;
          if (_prep <= 0) {
            _prepping = false;
            showMessage(context, 'Start speaking now. You have up to two minutes.');
          }
        } else if (_listening) {
          _talk--;
          if (_talk <= 0) _stopListening();
        }
      }
      if (_listening && !_speech.isListening) _listening = false;
    });
  }

  Future<void> _ask() async {
    final rate = _ctrl.data.profile.speechRate;
    if (_q.part == 2) {
      setState(() {
        _prep = 60;
        _talk = 120;
        _prepping = true;
      });
    }
    await _tts.speak(_q.spoken, Lang.en, rate: rate);
  }

  Future<void> _toggleMic() async {
    if (_listening) return _stopListening();
    if (_q.part == 2 && _prepping) {
      setState(() => _prepping = false);
    }
    await _tts.stop();
    _base = _answers[_i].text.trim();
    final ok = await _speech.start(Lang.en, (text, isFinal) {
      if (!mounted) return;
      final combined = [_base, text].where((s) => s.isNotEmpty).join(' ');
      setState(() => _answers[_i].text = combined);
      if (isFinal) _base = combined;
    });
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Speech recognition is not available on this phone. You can type your answer instead.');
      return;
    }
    setState(() => _listening = true);
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    if (mounted) setState(() => _listening = false);
  }

  void _next() {
    _stopListening();
    if (_i < _qs.length - 1) {
      setState(() => _i++);
      _ask();
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await _stopListening();
    await _tts.stop();
    final answered = [for (var k = 0; k < _qs.length; k++) if (_answers[k].text.trim().split(RegExp(r'\s+')).length >= 5) k];
    if (answered.isEmpty) {
      if (mounted) showMessage(context, 'Answer at least one question (a sentence or two) before finishing.');
      return;
    }
    setState(() => _finished = true);
    final ai = ref.read(aiServiceProvider);
    if (!ai.available) {
      _ctrl.completeActivity(planKey: 'en-speaking', lang: Lang.en, skill: 'speaking', label: 'IELTS Speaking practice', start: _start);
      widget.onFinished?.call(null, const [], const []);
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await ai.run(
        AiTask.assessSpeaking,
        {
          'en_level': _ctrl.data.profile.enLevel,
          'ielts_target': _ctrl.data.profile.ieltsTarget,
          'answers': [
            for (final k in answered) {'part': _qs[k].part, 'question': _qs[k].spoken, 'transcript': _answers[k].text.trim()},
          ],
        },
        validate: (j) => j['criteria'] is List && (j['criteria'] as List).length == 3 && (j['criteria'] as List).every((c) => c is Map && isValidBand(c['band'])),
      );
      final crit = (r['criteria'] as List).cast<Map>();
      final band = roundBand(crit.map((c) => parseBand(c['band'])).reduce((a, b) => a + b) / 3);
      _ctrl.addSpeakingBand(band);
      _ctrl.addCorrections(Lang.en, [for (final c in (r['corrections'] as List? ?? const [])) ?Correction.fromAi(c, from: 'Speaking')]);
      _ctrl.noteWeaknesses(Lang.en, [for (final w in (r['weaknesses'] as List? ?? const [])) if (w is Map && w['category'] is String) w['category'] as String]);
      _ctrl.completeActivity(
        planKey: 'en-speaking',
        lang: Lang.en,
        skill: 'speaking',
        label: 'IELTS Speaking (${answered.length} answers)',
        start: _start,
        score: band,
        max: 9,
        source: ScoreSource.aiEstimate,
      );
      setState(() {
        _result = r;
        _band = band;
      });
      widget.onFinished?.call(
        band,
        [for (final s in (r['strengths'] as List? ?? const [])) '$s'],
        [for (final w in (r['weaknesses'] as List? ?? const [])) if (w is Map) '${w['category']}: ${w['detail']}'],
      );
    } on AiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_finished) return _resultsView();
    final q = _q;
    final rate = ref.watch(appProvider.select((s) => s.data.profile.speechRate));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
      Center(
        child: Text('Part ${q.part} of 3 • ${clock(_elapsed)}', style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
      ),
      const SizedBox(height: 8),
      LinearBar(value: (_i + 1) / _qs.length, color: AppColors.english),
      const SizedBox(height: 14),
      ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: 190,
          child: Stack(fit: StackFit.expand, children: [
            const ExaminerArt(),
            Positioned(
              left: 10,
              top: 10,
              child: PracticeLabel('Question ${_i + 1} of ${_qs.length}'),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(q.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, height: 1.35)),
          if (q.cue != null) ...[
            const SizedBox(height: 8),
            Text('You should say:', style: TextStyle(color: mutedText(context))),
            for (final p in q.cue!.points) Text('•  $p'),
            const SizedBox(height: 8),
            Row(children: [
              Icon(_prepping ? Icons.hourglass_top_rounded : Icons.timer_outlined, size: 18, color: AppColors.amber),
              const SizedBox(width: 6),
              Text(_prepping ? 'Preparation: ${clock(_prep)} (make notes in your head)' : 'Speaking time left: ${clock(_talk)}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ],
        ]),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _answers[_i],
        minLines: 3,
        maxLines: 8,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(hintText: 'Your answer appears here as you speak. You can also type.'),
      ),
      const SizedBox(height: 16),
      Center(
        child: Column(children: [
          GestureDetector(
            onTap: _toggleMic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: _listening ? 92 : 84,
              height: _listening ? 92 : 84,
              decoration: BoxDecoration(
                color: _listening ? AppColors.error : AppColors.blue,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: (_listening ? AppColors.error : AppColors.blue).withValues(alpha: 0.35), blurRadius: 18, spreadRadius: 2)],
              ),
              child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 40),
            ),
          ),
          const SizedBox(height: 8),
          Text(_listening ? 'Listening… tap to stop' : 'Tap to speak', style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
      ),
      const SizedBox(height: 14),
      Row(children: [
        TextButton.icon(onPressed: () => _tts.speak(q.spoken, Lang.en, rate: rate), icon: const Icon(Icons.replay_rounded), label: const Text('Replay')),
        const Spacer(),
        FilledButton(onPressed: _answers[_i].text.trim().isEmpty ? null : _next, child: Text(_i < _qs.length - 1 ? 'Next question' : 'Finish')),
        const Spacer(),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.error),
          onPressed: _finish,
          icon: const Icon(Icons.stop_circle_rounded),
          label: const Text('End'),
        ),
      ]),
      const SizedBox(height: 6),
      Text('FluentMe assesses a transcript of what you say, so it can estimate fluency, vocabulary and grammar, but not pronunciation.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
    ]);
  }

  Widget _resultsView() {
    final r = _result;
    final ai = ref.watch(aiServiceProvider);
    List<Map> listOf(String k) => [for (final x in (r?[k] as List? ?? const [])) if (x is Map) x];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
      if (_busy) const LoadingRow('Your examiner is reviewing your answers…'),
      if (_error != null) ...[
        Text(_error!, style: const TextStyle(color: AppColors.error)),
        TextButton(onPressed: _finish, child: const Text('Try again')),
      ],
      if (!ai.available && r == null) ...[
        AiUnavailableCard(ai.unavailableReason ?? ''),
        const SizedBox(height: 12),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Your answers', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            for (var k = 0; k < _qs.length; k++)
              if (_answers[k].text.trim().isNotEmpty) ...[
                const Divider(height: 20),
                Text(_qs[k].text, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(_answers[k].text),
              ],
            const SizedBox(height: 10),
            Text('Self-check: Did you extend each answer with a reason and an example? Did you use linking words such as "however" and "for instance"?',
                style: TextStyle(color: mutedText(context))),
          ]),
        ),
      ],
      if (r != null) ...[
        AppCard(
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Estimated band (3 of 4 criteria)', style: TextStyle(color: mutedText(context))),
              Text(_band!.toStringAsFixed(1), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w800, color: AppColors.english)),
            ]),
            const Spacer(),
            const SourceBadge(ScoreSource.aiEstimate, short: true),
          ]),
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final c in (r['criteria'] as List).cast<Map>()) ...[
              Row(children: [
                Expanded(child: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                Text(parseBand(c['band']).toStringAsFixed(1), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.english)),
              ]),
              Text('${c['feedback'] ?? ''}', style: TextStyle(color: mutedText(context))),
              const Divider(height: 22),
            ],
            const Row(children: [
              Expanded(child: Text('Pronunciation', style: TextStyle(fontWeight: FontWeight.w700))),
              Text('Not assessed'),
            ]),
          ]),
        ),
        if (listOf('corrections').isNotEmpty) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Corrections', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              for (final c in listOf('corrections')) ...[
                const Divider(height: 20),
                Text('${c['original']}', style: const TextStyle(color: AppColors.error, decoration: TextDecoration.lineThrough)),
                Text('${c['corrected']}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                Text('${c['explanation'] ?? ''}', style: TextStyle(color: mutedText(context), fontSize: 13.5)),
              ],
            ]),
          ),
        ],
        if (listOf('natural').isNotEmpty) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Natural expressions to try', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              for (final n in listOf('natural'))
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${n['phrase']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${n['use'] ?? ''}', style: TextStyle(color: mutedText(context), fontSize: 13.5)),
                      ]),
                    ),
                    SpeakButton('${n['phrase']}', Lang.en, size: 34),
                  ]),
                ),
            ]),
          ),
        ],
        if (r['improved_answer'] is String) ...[
          const SizedBox(height: 10),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(child: Text('Model answer', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                SpeakButton(r['improved_answer'] as String, Lang.en),
              ]),
              Text(r['improved_answer'] as String, style: const TextStyle(height: 1.5)),
            ]),
          ),
        ],
        if (r['exercise'] is String) ...[
          const SizedBox(height: 10),
          AppCard(
            color: AppColors.amber.withValues(alpha: 0.12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Exercise for your weakest area', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(r['exercise'] as String),
            ]),
          ),
        ],
      ],
    ]);
  }
}
