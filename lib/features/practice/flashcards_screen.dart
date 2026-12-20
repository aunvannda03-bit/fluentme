import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/content/english_content.dart';
import '../../data/content/practice.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';

/// Flashcards with spaced repetition (Leitner boxes). Works offline.
class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key, required this.lang});
  final Lang lang;
  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> {
  late final List<WordCard> _all = widget.lang == Lang.en ? englishWords : chineseWords;
  late List<WordCard> _queue;
  int _i = 0, _reviewed = 0;
  bool _shown = false;
  final _start = DateTime.now();
  String? _example;
  DialogueLine? _zhExample;
  bool _exLoading = false;

  late final AppController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    final srs = ref.read(appProvider).data.of(widget.lang).srs;
    final now = DateTime.now();
    final due = _all.where((w) => srs[w.word] != null && !srs[w.word]!.due.isAfter(now)).toList()..shuffle();
    final fresh = _all.where((w) => srs[w.word] == null).take(8);
    _queue = [...due, ...fresh].take(15).toList();
  }

  @override
  void dispose() {
    if (_reviewed >= 3) {
      // Deferred: providers must not change while the tree is being torn down.
      final ctrl = _ctrl, lang = widget.lang, n = _reviewed, start = _start;
      Future.microtask(() => ctrl.completeActivity(
            planKey: lang == Lang.zh ? 'zh-vocab' : null,
            lang: lang,
            skill: 'vocabulary',
            label: 'Flashcards ($n cards)',
            start: start,
          ));
    }
    super.dispose();
  }

  void _grade(int g) {
    final w = _queue[_i];
    ref.read(appProvider.notifier).gradeCard(widget.lang, w.word, g);
    if (g == 0) _queue.add(w);
    setState(() {
      _reviewed++;
      _i++;
      _shown = false;
      _example = null;
      _zhExample = null;
    });
  }

  Future<void> _loadExample(WordCard w) async {
    setState(() => _exLoading = true);
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.example,
        {'lang': widget.lang.name, 'word': w.word, 'pinyin': w.pinyin, 'meaning': w.meaning},
        validate: (j) => j['sentence'] is String,
      );
      setState(() {
        if (widget.lang == Lang.zh) {
          _zhExample = DialogueLine('', '${r['sentence']}', pinyin: r['pinyin'] as String?, english: r['english'] as String?);
        } else {
          _example = '${r['sentence']}';
        }
      });
    } on AiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _exLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zh = widget.lang == Lang.zh;
    final st = Stats(ref.watch(appProvider).data);
    final ai = ref.watch(aiServiceProvider);
    final color = zh ? AppColors.chinese : AppColors.english;
    return Scaffold(
      appBar: AppBar(title: Text(zh ? 'Chinese vocabulary' : 'Academic vocabulary')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _i >= _queue.length
            ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Icon(Icons.task_alt_rounded, size: 72, color: color),
                const SizedBox(height: 12),
                Text(_reviewed == 0 ? 'All caught up' : 'Session complete',
                    textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                Text('$_reviewed cards reviewed · ${st.known(widget.lang)} words known',
                    textAlign: TextAlign.center, style: TextStyle(color: mutedText(context))),
                const SizedBox(height: 20),
                if (zh) FilledButton(onPressed: () => context.pushReplacement('/chinese/characters'), child: const Text('Practise characters')),
              ])
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${_i + 1} of ${_queue.length} · ${st.studied(widget.lang)} of ${_all.length} words studied',
                    style: TextStyle(color: mutedText(context))),
                const SizedBox(height: 6),
                LinearBar(value: _i / _queue.length, color: color),
                const SizedBox(height: 16),
                Expanded(child: _card(_queue[_i], zh, ai.available)),
                const SizedBox(height: 12),
                if (!_shown)
                  FilledButton(onPressed: () => setState(() => _shown = true), child: const Text('Show answer'))
                else
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => _grade(0), child: const Text('Again'))),
                    const SizedBox(width: 8),
                    Expanded(child: FilledButton(onPressed: () => _grade(1), child: const Text('Good'))),
                    const SizedBox(width: 8),
                    Expanded(child: OutlinedButton(onPressed: () => _grade(2), child: const Text('Easy'))),
                  ]),
                const SizedBox(height: 6),
                Text('Cards you find hard come back sooner.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
              ]),
      ),
    );
  }

  Widget _card(WordCard w, bool zh, bool aiOn) => AppCard(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(w.word, textAlign: TextAlign.center, style: TextStyle(fontSize: zh ? 72 : 38, fontWeight: zh ? FontWeight.w500 : FontWeight.w800)),
          const SizedBox(height: 8),
          SpeakButton(w.word, widget.lang, size: 48, filled: true),
          if (_shown) ...[
            const SizedBox(height: 16),
            if (zh) Text(w.pinyin ?? '', style: const TextStyle(fontSize: 24, color: AppColors.chinese, fontWeight: FontWeight.w600)),
            Text(w.meaning, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
            if (!zh) ...[const SizedBox(height: 8), Text(w.example, textAlign: TextAlign.center, style: TextStyle(fontStyle: FontStyle.italic, color: mutedText(context)))],
            if (_example != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_example!, textAlign: TextAlign.center, style: TextStyle(fontStyle: FontStyle.italic, color: mutedText(context)))),
            if (_zhExample != null) Padding(padding: const EdgeInsets.only(top: 12), child: ZhLine(_zhExample!, mode: 'full', fontSize: 19)),
            if (aiOn && _example == null && _zhExample == null)
              TextButton.icon(
                onPressed: _exLoading ? null : () => _loadExample(w),
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(_exLoading ? 'Writing an example…' : (zh ? 'Example sentence' : 'Another example')),
              ),
          ],
        ]),
      );
}
