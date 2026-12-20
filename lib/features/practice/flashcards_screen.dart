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

/// All flashcard words for a language: the learner's own words first, then
/// the built-in words.
List<WordCard> deckFor(AppData d, Lang lang) => [
      for (final c in d.of(lang).custom) WordCard(c.word, c.meaning, c.example ?? '', pinyin: c.pinyin),
      ...(lang == Lang.en ? englishWords : chineseWords),
    ];

/// Flashcards with spaced repetition, a searchable word list and the
/// learner's own words. Works offline.
class FlashcardsScreen extends ConsumerStatefulWidget {
  const FlashcardsScreen({super.key, required this.lang});
  final Lang lang;
  @override
  ConsumerState<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends ConsumerState<FlashcardsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late List<WordCard> _queue;
  int _i = 0, _reviewed = 0;
  bool _shown = false;
  final _start = DateTime.now();
  String? _example;
  DialogueLine? _zhExample;
  bool _exLoading = false;
  String _query = '';
  late final AppController _ctrl;

  bool get _zh => widget.lang == Lang.zh;

  @override
  void initState() {
    super.initState();
    _ctrl = ref.read(appProvider.notifier);
    _buildQueue();
  }

  void _buildQueue() {
    final d = _ctrl.data;
    final srs = d.of(widget.lang).srs;
    final now = DateTime.now();
    final all = deckFor(d, widget.lang);
    final due = all.where((w) => srs[w.word] != null && !srs[w.word]!.due.isAfter(now)).toList()..shuffle();
    final fresh = all.where((w) => srs[w.word] == null).take(8);
    _queue = [...due, ...fresh].take(15).toList();
    _i = 0;
    _shown = false;
  }

  @override
  void dispose() {
    _tabs.dispose();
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
    _ctrl.gradeCard(widget.lang, w.word, g);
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
        if (_zh) {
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
    final d = ref.watch(appProvider).data;
    return Scaffold(
      appBar: AppBar(
        title: Text(_zh ? 'Chinese vocabulary' : 'English vocabulary'),
        bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'Review'), Tab(text: 'Word list')]),
      ),
      floatingActionButton: ListenableBuilder(
        listenable: _tabs,
        builder: (context, _) => _tabs.index == 1
            ? FloatingActionButton.extended(onPressed: _addWord, icon: const Icon(Icons.add_rounded), label: const Text('Add word'))
            : const SizedBox.shrink(),
      ),
      body: TabBarView(controller: _tabs, children: [_review(d), _list(d)]),
    );
  }

  // ------------------------------------------------------------------ review
  Widget _review(AppData d) {
    final st = Stats(d);
    final ai = ref.watch(aiServiceProvider);
    final color = _zh ? AppColors.chinese : AppColors.english;
    final total = deckFor(d, widget.lang).length;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _i >= _queue.length
          ? Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Icon(Icons.task_alt_rounded, size: 72, color: color),
              const SizedBox(height: 12),
              Text(_reviewed == 0 ? 'All caught up' : 'Session complete', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text('$_reviewed cards reviewed · ${st.known(widget.lang)} words known', textAlign: TextAlign.center, style: TextStyle(color: mutedText(context))),
              const SizedBox(height: 20),
              OutlinedButton(onPressed: () => setState(_buildQueue), child: const Text('Check for more cards')),
              const SizedBox(height: 8),
              if (_zh) FilledButton(onPressed: () => context.push('/chinese/characters'), child: const Text('Practise characters')),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${_i + 1} of ${_queue.length} · ${st.studied(widget.lang)} of $total words studied', style: TextStyle(color: mutedText(context))),
              const SizedBox(height: 6),
              LinearBar(value: _i / _queue.length, color: color),
              const SizedBox(height: 16),
              Expanded(child: _card(_queue[_i], ai.available)),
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
    );
  }

  Widget _card(WordCard w, bool aiOn) => AppCard(
        child: SingleChildScrollView(
          child: Column(children: [
            const SizedBox(height: 20),
            Text(w.word, textAlign: TextAlign.center, style: TextStyle(fontSize: _zh ? 72 : 38, fontWeight: _zh ? FontWeight.w500 : FontWeight.w800)),
            const SizedBox(height: 8),
            SpeakButton(w.word, widget.lang, size: 48, filled: true),
            if (_shown) ...[
              const SizedBox(height: 16),
              if (_zh && w.pinyin != null) Text(w.pinyin!, style: const TextStyle(fontSize: 24, color: AppColors.chinese, fontWeight: FontWeight.w600)),
              Text(w.meaning, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
              if (w.example.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(w.example, textAlign: TextAlign.center, style: TextStyle(fontStyle: FontStyle.italic, color: mutedText(context))),
              ],
              if (_example != null)
                Padding(padding: const EdgeInsets.only(top: 8), child: Text(_example!, textAlign: TextAlign.center, style: TextStyle(fontStyle: FontStyle.italic, color: mutedText(context)))),
              if (_zhExample != null) Padding(padding: const EdgeInsets.only(top: 12), child: ZhLine(_zhExample!, mode: 'full', fontSize: 19)),
              if (aiOn && _example == null && _zhExample == null)
                TextButton.icon(
                  onPressed: _exLoading ? null : () => _loadExample(w),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text(_exLoading ? 'Writing an example…' : (_zh ? 'Example sentence' : 'Another example')),
                ),
            ],
            const SizedBox(height: 20),
          ]),
        ),
      );

  // --------------------------------------------------------------- word list
  Widget _list(AppData d) {
    final q = _query.trim().toLowerCase();
    final srs = d.of(widget.lang).srs;
    final customWords = {for (final c in d.of(widget.lang).custom) c.word};
    final all = deckFor(d, widget.lang);
    final list = q.isEmpty
        ? all
        : all
            .where((w) =>
                w.word.toLowerCase().contains(q) ||
                w.meaning.toLowerCase().contains(q) ||
                (w.pinyin ?? '').toLowerCase().contains(q) ||
                _stripTones(w.pinyin ?? '').replaceAll(' ', '').contains(q.replaceAll(' ', '')))
            .toList();
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search_rounded),
            hintText: _zh ? 'Search 汉字, pinyin or English' : 'Search words or meanings',
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Text('${list.length} words', style: TextStyle(color: mutedText(context), fontSize: 13)),
          const Spacer(),
          Text('${customWords.length} added by you', style: TextStyle(color: mutedText(context), fontSize: 13)),
        ]),
      ),
      Expanded(
        child: list.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('No words match "${_query.trim()}".', style: TextStyle(color: mutedText(context))),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: () => _addWord(initial: _query.trim()),
                      icon: const Icon(Icons.add_rounded),
                      label: Text('Add "${_query.trim()}"'),
                    ),
                  ]),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 6),
                itemBuilder: (context, i) {
                  final w = list[i];
                  final box = srs[w.word]?.box;
                  final mine = customWords.contains(w.word);
                  return AppCard(
                    padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Flexible(
                              child: Text(w.word, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: _zh ? 22 : 16, fontWeight: FontWeight.w700)),
                            ),
                            if (w.pinyin != null) ...[
                              const SizedBox(width: 8),
                              Flexible(child: Text(w.pinyin!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.chinese))),
                            ],
                          ]),
                          Text(w.meaning, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: mutedText(context))),
                          const SizedBox(height: 4),
                          Wrap(spacing: 6, children: [
                            _tag(box == null ? 'New' : (box >= 3 ? 'Known' : 'Learning'),
                                box == null ? AppColors.listening : (box >= 3 ? AppColors.success : AppColors.amber)),
                            if (mine) _tag('My word', AppColors.writing),
                          ]),
                        ]),
                      ),
                      SpeakButton(w.word, widget.lang, size: 36),
                      if (mine)
                        IconButton(tooltip: 'Delete', onPressed: () => _confirmDelete(w.word), icon: const Icon(Icons.delete_outline_rounded)),
                    ]),
                  );
                },
              ),
      ),
    ]);
  }

  static String _stripTones(String s) {
    const groups = {'āáǎà': 'a', 'ēéěè': 'e', 'īíǐì': 'i', 'ōóǒò': 'o', 'ūúǔù': 'u', 'ǖǘǚǜü': 'v'};
    var out = s.toLowerCase();
    groups.forEach((chars, plain) {
      for (final ch in chars.split('')) {
        out = out.replaceAll(ch, plain);
      }
    });
    return out;
  }

  Widget _tag(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: c.withValues(alpha: 0.13), borderRadius: BorderRadius.circular(20)),
        child: Text(t, style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
      );

  Future<void> _confirmDelete(String word) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete "$word"?'),
        content: const Text('It will be removed from your flashcards along with its review history.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) _ctrl.deleteCustomWord(widget.lang, word);
  }

  Future<void> _addWord({String initial = ''}) async {
    final word = TextEditingController(text: initial);
    final meaning = TextEditingController();
    final pinyin = TextEditingController();
    final example = TextEditingController();
    final aiOn = ref.read(aiServiceProvider).available;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) {
        var filling = false;
        String? err;
        return StatefulBuilder(
          builder: (c, set) => Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(c).bottom + 20),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(_zh ? 'Add a Chinese word' : 'Add an English word', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                TextField(controller: word, autofocus: initial.isEmpty, decoration: InputDecoration(labelText: _zh ? 'Word (汉字)' : 'Word or phrase')),
                if (_zh) ...[const SizedBox(height: 10), TextField(controller: pinyin, decoration: const InputDecoration(labelText: 'Pinyin (e.g. nǐ hǎo)'))],
                const SizedBox(height: 10),
                TextField(controller: meaning, decoration: const InputDecoration(labelText: 'Meaning')),
                const SizedBox(height: 10),
                TextField(controller: example, decoration: const InputDecoration(labelText: 'Example sentence (optional)')),
                if (err != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err!, style: const TextStyle(color: AppColors.error))),
                const SizedBox(height: 12),
                if (aiOn)
                  OutlinedButton.icon(
                    onPressed: filling
                        ? null
                        : () async {
                            if (word.text.trim().isEmpty) return set(() => err = 'Type the word first.');
                            set(() {
                              filling = true;
                              err = null;
                            });
                            try {
                              final r = await ref.read(aiServiceProvider).run(
                                AiTask.defineWord,
                                {'lang': widget.lang.name, 'word': word.text.trim()},
                                validate: (j) => j['meaning'] is String,
                              );
                              meaning.text = '${r['meaning']}';
                              if (_zh && r['pinyin'] is String) pinyin.text = r['pinyin'] as String;
                              if (r['example'] is String) example.text = r['example'] as String;
                            } on AiException catch (e) {
                              err = e.message;
                            }
                            set(() => filling = false);
                          },
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(filling ? 'Filling in…' : 'Fill in with AI'),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () {
                    if (word.text.trim().isEmpty || meaning.text.trim().isEmpty) return set(() => err = 'Enter the word and its meaning.');
                    final ok = _ctrl.addCustomWord(
                      widget.lang,
                      CustomWord(
                        word: word.text.trim(),
                        meaning: meaning.text.trim(),
                        pinyin: _zh && pinyin.text.trim().isNotEmpty ? pinyin.text.trim() : null,
                        example: example.text.trim().isEmpty ? null : example.text.trim(),
                      ),
                    );
                    if (!ok) return set(() => err = 'This word is already in your list.');
                    Navigator.pop(c, true);
                  },
                  child: const Text('Save word'),
                ),
              ]),
            ),
          ),
        );
      },
    );
    for (final t in [word, meaning, pinyin, example]) {
      t.dispose();
    }
    if (saved == true && mounted) {
      showMessage(context, 'Word added. It will appear in your next review.');
      setState(_buildQueue);
    }
  }
}
