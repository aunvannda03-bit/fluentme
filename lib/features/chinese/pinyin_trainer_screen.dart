import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';

/// Pinyin trainer: hear words, learn the four tones, take a tone quiz, and
/// record yourself to compare with the model voice.
class PinyinTrainerScreen extends ConsumerStatefulWidget {
  const PinyinTrainerScreen({super.key});
  @override
  ConsumerState<PinyinTrainerScreen> createState() => _PinyinTrainerScreenState();
}

class _PinyinTrainerScreenState extends ConsumerState<PinyinTrainerScreen> {
  final _rnd = Random();
  int _word = 0;
  bool _recording = false;
  bool _hasTake = false;
  int _practice = 0;
  final _start = DateTime.now();
  late final TtsService _tts;
  late final VoiceRecorder _rec;
  late final AppController _ctrl;

  // Tone quiz state
  bool _quiz = false;
  int _round = 0, _right = 0;
  List<(String, String)>? _set;
  int _answerTone = 0;
  int? _picked;
  static const _rounds = 10;

  @override
  void initState() {
    super.initState();
    _tts = ref.read(ttsProvider);
    _rec = ref.read(recorderProvider);
    _ctrl = ref.read(appProvider.notifier);
  }

  @override
  void dispose() {
    _tts.stop();
    if (_recording) _rec.stop();
    if (_practice >= 3) {
      final ctrl = _ctrl, start = _start, n = _practice;
      Future.microtask(() => ctrl.completeActivity(planKey: 'zh-pinyin', lang: Lang.zh, skill: 'pinyin', label: 'Pinyin practice ($n items)', start: start));
    }
    super.dispose();
  }

  double get _rate => ref.read(appProvider).data.profile.speechRate;
  Future<void> _say(String t) async {
    final ok = await _tts.speak(t, Lang.zh, rate: min(_rate, 0.9));
    if (!ok && mounted) showVoiceHelp(context, Lang.zh);
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      final path = await _rec.stop();
      setState(() {
        _recording = false;
        _hasTake = path != null;
        _practice++;
      });
      if (path != null) await _compare();
      return;
    }
    await _tts.stop();
    final ok = await _rec.start();
    if (!mounted) return;
    if (!ok) {
      showMessage(context, 'Microphone permission is needed to record. You can allow it in your phone settings.');
      return;
    }
    setState(() => _recording = true);
  }

  Future<void> _compare() async {
    final w = chineseWords[_word];
    await _say(w.word);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await _rec.playLast();
  }

  void _startQuiz() => setState(() {
        _quiz = true;
        _round = 0;
        _right = 0;
        _nextRound();
      });

  void _nextRound() {
    _set = toneSets[_rnd.nextInt(toneSets.length)];
    _answerTone = _rnd.nextInt(4);
    _picked = null;
    _round++;
    _say(_set![_answerTone].$1);
  }

  void _pick(int t) {
    if (_picked != null) return;
    setState(() {
      _picked = t;
      if (t == _answerTone) _right++;
    });
    if (_round >= _rounds) {
      _ctrl.completeActivity(
        planKey: 'zh-pinyin',
        lang: Lang.zh,
        skill: 'pinyin',
        label: 'Tone recognition quiz',
        start: _start,
        score: _right.toDouble(),
        max: _rounds.toDouble(),
        source: ScoreSource.objective,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = chineseWords[_word];
    return Scaffold(
      appBar: AppBar(title: const Text('Pinyin Trainer'), actions: [
        TextButton(onPressed: () => context.push('/chinese/basics'), child: const Text('Basics')),
      ]),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        if (!_quiz) ...[
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
            child: Column(children: [
              Row(children: [
                IconButton(
                  onPressed: () => setState(() {
                    _word = (_word - 1 + chineseWords.length) % chineseWords.length;
                    _hasTake = false;
                  }),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: 'Previous word',
                ),
                Expanded(
                  child: Column(children: [
                    Text(w.word, style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w500)),
                    Text(w.pinyin ?? '', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
                    Text(w.meaning, style: TextStyle(fontSize: 18, color: mutedText(context))),
                  ]),
                ),
                IconButton(
                  onPressed: () => setState(() {
                    _word = (_word + 1) % chineseWords.length;
                    _hasTake = false;
                    _practice++;
                  }),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: 'Next word',
                ),
              ]),
              const SizedBox(height: 8),
              SpeakButton(w.word, Lang.zh, size: 52, filled: true),
            ]),
          ),
          const SectionTitle('The four tones', trailing: 'Tap to hear'),
          Row(children: [
            for (var t = 0; t < 4; t++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _ToneButton(
                    tone: t,
                    subtitle: toneSets[0][t].$2,
                    onTap: () {
                      _say(toneSets[0][t].$1);
                      setState(() => _practice++);
                    },
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          Text('妈 mā mother · 麻 má hemp · 马 mǎ horse · 骂 mà to scold', textAlign: TextAlign.center, style: TextStyle(color: mutedText(context), fontSize: 13)),
          const SizedBox(height: 18),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _recording ? AppColors.error : AppColors.blue),
            onPressed: _toggleRecord,
            icon: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded),
            label: Text(_recording ? 'Stop and compare' : 'Record & Compare'),
          ),
          if (_hasTake && !_recording)
            TextButton.icon(onPressed: _compare, icon: const Icon(Icons.replay_rounded), label: const Text('Play model, then my recording')),
          Text('Say the word, then listen to the model voice and your recording one after the other. FluentMe does not grade tones automatically yet.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
          const SizedBox(height: 18),
          OutlinedButton.icon(onPressed: _startQuiz, icon: const Icon(Icons.quiz_rounded), label: const Text('Tone quiz: hear it, pick the tone')),
        ] else
          _quizView(),
      ]),
    );
  }

  Widget _quizView() {
    final done = _round >= _rounds && _picked != null;
    final set = _set!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Round $_round of $_rounds', style: TextStyle(color: mutedText(context))),
      const SizedBox(height: 6),
      LinearBar(value: _round / _rounds, color: AppColors.chinese),
      const SizedBox(height: 16),
      AppCard(
        child: Column(children: [
          FilledButton.icon(onPressed: () => _say(set[_answerTone].$1), icon: const Icon(Icons.volume_up_rounded), label: const Text('Listen again')),
          const SizedBox(height: 16),
          Row(children: [
            for (var t = 0; t < 4; t++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _ToneButton(
                    tone: t,
                    highlight: _picked == null ? null : (t == _answerTone ? AppColors.success : (t == _picked ? AppColors.error : null)),
                    onTap: () => _pick(t),
                  ),
                ),
              ),
          ]),
          if (_picked != null) ...[
            const SizedBox(height: 14),
            Text(_picked == _answerTone ? 'Correct!' : 'Not quite', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _picked == _answerTone ? AppColors.success : AppColors.error)),
            Text('${set[_answerTone].$1}  ${set[_answerTone].$2}  (tone ${_answerTone + 1})', style: const TextStyle(fontSize: 22)),
            Text(set.map((x) => '${x.$1} ${x.$2}').join(' · '), style: TextStyle(color: mutedText(context))),
          ],
        ]),
      ),
      const SizedBox(height: 14),
      if (done) ...[
        AppCard(child: Row(children: [Text('$_right / $_rounds', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)), const SizedBox(width: 12), const SourceBadge(ScoreSource.objective)])),
        const SizedBox(height: 10),
        FilledButton(onPressed: _startQuiz, child: const Text('Play again')),
        TextButton(onPressed: () => setState(() => _quiz = false), child: const Text('Back to trainer')),
      ] else if (_picked != null)
        FilledButton(onPressed: () => setState(_nextRound), child: const Text('Next')),
    ]);
  }
}

class _ToneButton extends StatelessWidget {
  const _ToneButton({required this.tone, required this.onTap, this.subtitle, this.highlight});
  final int tone;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? highlight;
  static const _labels = ['1st', '2nd', '3rd', '4th'];
  static const _colors = [AppColors.chinese, AppColors.listening, AppColors.english, AppColors.writing];

  @override
  Widget build(BuildContext context) => Material(
        color: (highlight ?? Theme.of(context).colorScheme.surface).withValues(alpha: highlight == null ? 1 : 0.15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: highlight ?? (isDark(context) ? const Color(0xFF2B3A5A) : const Color(0xFFDCE4F0)), width: highlight == null ? 1 : 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              SizedBox(width: 40, height: 26, child: CustomPaint(painter: _ToneMark(tone, _colors[tone]))),
              const SizedBox(height: 6),
              Text(_labels[tone], style: const TextStyle(fontWeight: FontWeight.w700)),
              if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 12, color: mutedText(context))),
            ]),
          ),
        ),
      );
}

/// Draws the pitch contour of each tone: level, rising, dipping, falling.
class _ToneMark extends CustomPainter {
  _ToneMark(this.tone, this.color);
  final int tone;
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path();
    switch (tone) {
      case 0:
        path
          ..moveTo(2, s.height * 0.3)
          ..lineTo(s.width - 2, s.height * 0.3);
      case 1:
        path
          ..moveTo(2, s.height - 3)
          ..lineTo(s.width - 2, 3);
      case 2:
        path
          ..moveTo(2, s.height * 0.35)
          ..quadraticBezierTo(s.width * 0.4, s.height * 1.3, s.width - 2, 3);
      default:
        path
          ..moveTo(2, 3)
          ..lineTo(s.width - 2, s.height - 3);
    }
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _ToneMark old) => old.tone != tone || old.color != color;
}
