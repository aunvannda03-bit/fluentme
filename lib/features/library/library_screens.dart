import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/account.dart';
import '../../core/services/backend.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/fluency_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../diplomacy/diplomacy_hub.dart' show QuizBlock, cleanQuestions;

const libraryCategories = {
  'note_verbale': ('Note Verbale', Icons.mail_rounded),
  'press_conference': ('Press Conference', Icons.mic_external_on_rounded),
  'speech': ('Speech / Statement', Icons.campaign_rounded),
  'policy_brief': ('Policy Brief', Icons.description_rounded),
  'letter': ('Diplomatic Letter', Icons.drafts_rounded),
  'report': ('Report', Icons.summarize_rounded),
  'treaty': ('Treaty / Agreement', Icons.gavel_rounded),
  'other': ('Other', Icons.folder_rounded),
};

String _msg(Object e) {
  if (e is FunctionException) {
    final d = e.details;
    final err = d is Map ? d['error'] : null;
    if (err is Map && err['message'] is String) return err['message'] as String;
    return 'The server could not process this (error ${e.status}).';
  }
  if (e is StorageException) return 'Upload failed: ${e.message}';
  if (e is PostgrestException) return 'Could not save: ${e.message}';
  return 'Something went wrong. Check your connection and try again.';
}

String _uuid() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

/// Library Resources: documents uploaded by the administrator and turned into
/// lessons by AI.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  List<Map<String, dynamic>>? _items;
  String? _error;
  String? _cat;
  String _q = '';
  bool _uploading = false;
  String _uploadStep = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!Backend.signedIn) return;
    try {
      final rows = await Supabase.instance.client
          .from('library_items')
          .select('id,title,category,description,status,published,pages,error,created_at')
          .order('created_at', ascending: false);
      if (mounted) {
        setState(() {
          _items = List<Map<String, dynamic>>.from(rows);
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = _msg(e));
    }
  }

  Future<void> _upload() async {
    FilePickerResult? res;
    try {
      res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['pdf'], withData: true);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not open the file picker.');
      return;
    }
    final f = res?.files.single;
    final bytes = f?.bytes;
    if (f == null || bytes == null || !mounted) return;
    if (bytes.length > 20 * 1024 * 1024) {
      showMessage(context, 'Please choose a PDF smaller than 20 MB.');
      return;
    }
    final details = await showModalBottomSheet<(String, String, String)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => _UploadForm(fileName: f.name),
    );
    if (details == null || !mounted) return;
    final (title, category, description) = details;
    final safe = f.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '').replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    final path = '${_uuid()}/${safe.isEmpty ? 'document' : (safe.length > 100 ? safe.substring(0, 100) : safe)}.pdf';
    final db = Supabase.instance.client;
    setState(() {
      _uploading = true;
      _uploadStep = 'Uploading PDF…';
    });
    try {
      await db.storage.from('library').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'application/pdf'));
      final row = await db.from('library_items').insert({
        'title': title,
        'category': category,
        if (description.isNotEmpty) 'description': description,
        'file_path': path,
      }).select('id').single();
      if (mounted) setState(() => _uploadStep = 'Extracting text and building the lesson with AI… (up to a minute)');
      await _load();
      await db.functions.invoke('library-process', body: {'id': row['id']});
      if (mounted) showMessage(context, 'Lesson ready. Open it to check, then publish it for learners.');
    } catch (e) {
      if (mounted) showMessage(context, _msg(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authUserProvider).value;
    final admin = ref.watch(isAdminProvider).value ?? false;
    ref.listen(authUserProvider, (_, _) => _load());
    final q = _q.trim().toLowerCase();
    final items = [
      for (final it in _items ?? const <Map<String, dynamic>>[])
        if ((_cat == null || it['category'] == _cat) &&
            (q.isEmpty || '${it['title']} ${it['description'] ?? ''}'.toLowerCase().contains(q)))
          it,
    ];
    return PremiumPage(
      title: 'Library Resources',
      subtitle: 'Real documents turned into lessons',
      header: user == null
          ? null
          : TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Search the library',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
      bottom: admin && user != null
          ? GradientButton(label: _uploading ? 'Working…' : 'Upload PDF', icon: Icons.upload_file_rounded, onPressed: _uploading ? null : _upload)
          : null,
      children: [
        if (!Backend.ready)
          const AppCard(child: Text('This build is not connected to the server, so the library is not available.'))
        else if (user == null)
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Sign in to open the library', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Library documents are shared with signed-in learners.', style: TextStyle(color: mutedText(context))),
              const SizedBox(height: 10),
              FilledButton(onPressed: () => context.push('/sign-in'), child: const Text('Sign in')),
            ]),
          )
        else ...[
          if (_uploading)
            Padding(padding: const EdgeInsets.only(bottom: 12), child: LoadingRow(_uploadStep)),
          SizedBox(
            height: 42,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: const Text('All'), selected: _cat == null, onSelected: (_) => setState(() => _cat = null))),
              for (final e in libraryCategories.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(avatar: Icon(e.value.$2, size: 16), label: Text(e.value.$1), selected: _cat == e.key, onSelected: (_) => setState(() => _cat = e.key)),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          if (_error != null) AppCard(child: Text(_error!)),
          if (_items == null && _error == null) const LoadingRow('Loading the library…'),
          if (_items != null && items.isEmpty)
            AppCard(
              child: Text(
                admin
                    ? 'No documents yet. Tap "Upload PDF" to add a note verbale, press conference transcript or speech. '
                        'Upload only material you have the right to share with learners.'
                    : 'No documents here yet. The administrator will add notes verbales, press conferences, speeches and more.',
                style: TextStyle(color: mutedText(context), height: 1.4),
              ),
            ),
          for (final it in items) _tile(it, admin),
        ],
      ],
    );
  }

  Widget _tile(Map<String, dynamic> it, bool admin) {
    final cat = libraryCategories[it['category']] ?? libraryCategories['other']!;
    final status = '${it['status']}';
    final published = it['published'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () async {
          await context.push('/library/${it['id']}');
          _load();
        },
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: const Color(0xFF0E7C86).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(cat.$2, color: const Color(0xFF0E7C86)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${it['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text('${cat.$1}${it['pages'] != null ? ' · ${it['pages']} pages' : ''}', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
              if (admin)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(spacing: 6, children: [
                    TagPill(
                      switch (status) { 'ready' => 'Lesson ready', 'processing' => 'Processing', 'failed' => 'Failed', _ => 'Uploaded' },
                      color: switch (status) { 'ready' => AppColors.success, 'failed' => AppColors.error, _ => AppColors.amber },
                      filled: false,
                    ),
                    TagPill(published ? 'Published' : 'Not published', color: published ? AppColors.blue : Colors.grey, filled: false),
                  ]),
                ),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded),
        ]),
      ),
    );
  }
}

class _UploadForm extends StatefulWidget {
  const _UploadForm({required this.fileName});
  final String fileName;
  @override
  State<_UploadForm> createState() => _UploadFormState();
}

class _UploadFormState extends State<_UploadForm> {
  late final _title = TextEditingController(text: widget.fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '').replaceAll(RegExp(r'[_-]+'), ' '));
  final _desc = TextEditingController();
  String _cat = 'note_verbale';

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Add to the library', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          Text(widget.fileName, style: TextStyle(color: mutedText(context))),
          const SizedBox(height: 12),
          TextField(controller: _title, maxLength: 160, decoration: const InputDecoration(labelText: 'Title')),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _cat,
            decoration: const InputDecoration(labelText: 'Type of document'),
            items: [for (final e in libraryCategories.entries) DropdownMenuItem(value: e.key, child: Text(e.value.$1))],
            onChanged: (v) => setState(() => _cat = v ?? 'other'),
          ),
          const SizedBox(height: 8),
          TextField(controller: _desc, maxLength: 600, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Note for learners (optional)')),
          const SizedBox(height: 4),
          Text('Upload only documents you have the right to share. Text-based PDFs work best; scanned images cannot be read.',
              style: TextStyle(fontSize: 12, color: mutedText(context))),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              final t = _title.text.trim();
              if (t.isEmpty) return;
              Navigator.pop(context, (t, _cat, _desc.text.trim()));
            },
            child: const Text('Upload and build lesson'),
          ),
        ]),
      );
}

// ---------------------------------------------------------------------------

class LibraryItemScreen extends ConsumerStatefulWidget {
  const LibraryItemScreen({super.key, required this.id});
  final String id;
  @override
  ConsumerState<LibraryItemScreen> createState() => _LibraryItemScreenState();
}

class _LibraryItemScreenState extends ConsumerState<LibraryItemScreen> {
  Map<String, dynamic>? _it;
  String? _error;
  String _tab = 'lesson';
  bool _busy = false;
  final _start = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!Backend.signedIn) {
      setState(() => _error = 'Please sign in to open this document.');
      return;
    }
    try {
      final row = await Supabase.instance.client.from('library_items').select().eq('id', widget.id).single();
      if (mounted) setState(() => _it = row);
    } catch (e) {
      if (mounted) setState(() => _error = 'This document is not available.');
    }
  }

  Future<void> _openPdf() async {
    try {
      final url = await Supabase.instance.client.storage.from('library').createSignedUrl('${_it!['file_path']}', 600);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) showMessage(context, _msg(e));
    }
  }

  Future<void> _admin(String action) async {
    final db = Supabase.instance.client;
    setState(() => _busy = true);
    try {
      switch (action) {
        case 'publish':
          await db.from('library_items').update({'published': !(_it!['published'] == true)}).eq('id', widget.id);
        case 'process':
          await db.functions.invoke('library-process', body: {'id': widget.id});
        case 'delete':
          final ok = await showDialog<bool>(
            context: context,
            builder: (d) => AlertDialog(
              title: const Text('Delete this document?'),
              content: const Text('The PDF and its lesson will be permanently removed for everyone. This cannot be undone.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Delete')),
              ],
            ),
          );
          if (ok != true) return;
          await db.storage.from('library').remove(['${_it!['file_path']}']);
          await db.from('library_items').delete().eq('id', widget.id);
          if (mounted) context.pop();
          return;
      }
      await _load();
    } catch (e) {
      if (mounted) showMessage(context, _msg(e));
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(isAdminProvider).value ?? false;
    final it = _it;
    if (it == null) {
      return PremiumPage(title: 'Library', children: [_error != null ? AppCard(child: Text(_error!)) : const LoadingRow('Opening…')]);
    }
    final cat = libraryCategories[it['category']] ?? libraryCategories['other']!;
    final lesson = it['lesson'] is Map ? Map<String, dynamic>.from(it['lesson'] as Map) : null;
    final tabs = const [('lesson', 'Lesson'), ('vocab', 'Vocabulary'), ('quiz', 'Quiz'), ('speaking', 'Speaking'), ('text', 'Full text')];
    return PremiumPage(
      title: '${it['title']}',
      subtitle: '${cat.$1}${it['pages'] != null ? ' · ${it['pages']} pages' : ''}',
      children: [
        if (admin)
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Admin · status: ${it['status']}${it['published'] == true ? ' · published' : ' · not published'}', style: const TextStyle(fontWeight: FontWeight.w700)),
              if (it['error'] != null) Text('${it['error']}', style: const TextStyle(color: AppColors.error)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                  onPressed: _busy || it['status'] != 'ready' ? null : () => _admin('publish'),
                  icon: Icon(it['published'] == true ? Icons.visibility_off_rounded : Icons.publish_rounded),
                  label: Text(it['published'] == true ? 'Unpublish' : 'Publish to learners'),
                ),
                OutlinedButton.icon(onPressed: _busy ? null : () => _admin('process'), icon: const Icon(Icons.refresh_rounded), label: const Text('Rebuild lesson')),
                OutlinedButton.icon(onPressed: _busy ? null : () => _admin('delete'), icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error), label: const Text('Delete')),
              ]),
              if (_busy) const LoadingRow('Working…'),
            ]),
          ),
        if (it['description'] is String && (it['description'] as String).isNotEmpty) ...[
          const SizedBox(height: 10),
          AppCard(child: Text('${it['description']}', style: const TextStyle(height: 1.4))),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: _openPdf, icon: const Icon(Icons.picture_as_pdf_rounded), label: const Text('Open the original PDF')),
        const SizedBox(height: 10),
        if (lesson == null)
          AppCard(child: Text(it['status'] == 'processing' ? 'The lesson is being built…' : 'No lesson yet.', style: TextStyle(color: mutedText(context))))
        else ...[
          SizedBox(
            height: 42,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final (id, label) in tabs)
                Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(label), selected: _tab == id, onSelected: (_) => setState(() => _tab = id))),
            ]),
          ),
          const SizedBox(height: 10),
          ..._tabView(lesson, it),
          const SizedBox(height: 10),
          Text('Lesson content was generated by AI from this document. Check important details against the original PDF.',
              style: TextStyle(fontSize: 12, color: mutedText(context))),
        ],
      ],
    );
  }

  List<Widget> _tabView(Map<String, dynamic> l, Map<String, dynamic> it) {
    List<Map> list(String k) => [for (final x in (l[k] as List? ?? const [])) if (x is Map) x];
    switch (_tab) {
      case 'vocab':
        return [
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(children: [
              for (final v in list('vocabulary'))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${v['term']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${v['meaning'] ?? ''}${v['khmer'] is String ? '\n${v['khmer']}' : ''}'),
                  isThreeLine: v['khmer'] is String,
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    SpeakButton('${v['term']}', Lang.en, size: 34, accent: 'en-GB'),
                    IconButton(
                      icon: const Icon(Icons.bookmark_add_rounded),
                      onPressed: () {
                        final ok = ref.read(appProvider.notifier).addCustomWord(Lang.en, CustomWord(word: '${v['term']}', meaning: '${v['meaning'] ?? ''}'));
                        showMessage(context, ok ? 'Added to your English flashcards.' : 'Already in your flashcards.');
                      },
                    ),
                  ]),
                ),
            ]),
          ),
        ];
      case 'quiz':
        return [
          QuizBlock(
            questions: cleanQuestions(l['quiz']),
            onFinished: (s, m) => ref.read(appProvider.notifier).completeActivity(
                lang: Lang.en, skill: 'reading', label: 'Library · ${it['title']}', start: _start, score: s.toDouble(), max: m.toDouble(), source: ScoreSource.objective),
          ),
        ];
      case 'speaking':
        return [
          for (final sp in list('speaking'))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${sp['prompt']}', style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35)),
                  const SizedBox(height: 8),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text('Model: ${sp['model_answer'] ?? ''}', style: TextStyle(color: mutedText(context), height: 1.4))),
                    SpeakButton('${sp['model_answer'] ?? ''}', Lang.en, size: 34, accent: 'en-GB'),
                  ]),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/fluency/session',
                      extra: FluencyConfig(
                        topicId: 'diplomatic',
                        mode: FluencyMode.roleplay,
                        teacher: 'professional',
                        level: 'advanced',
                        accent: ref.read(appProvider).data.profile.accent,
                        scenario: 'Practice based on the document "${it['title']}" (${libraryCategories[it['category']]?.$1 ?? 'document'}). Task: ${sp['prompt']}',
                      ),
                    ),
                    icon: const Icon(Icons.record_voice_over_rounded),
                    label: const Text('Practise with the AI coach'),
                  ),
                ]),
              ),
            ),
        ];
      case 'text':
        return [AppCard(child: SelectableText('${it['content_text'] ?? ''}', style: const TextStyle(height: 1.5)))];
      default:
        return [
          AppCard(child: Text('${l['summary'] ?? ''}', style: const TextStyle(height: 1.45))),
          const SectionTitle('Structure'),
          for (final (i, p) in list('structure').indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(radius: 14, backgroundColor: const Color(0xFF0E7C86), child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${p['part']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${p['purpose'] ?? ''}', style: TextStyle(color: mutedText(context))),
                      if ('${p['example'] ?? ''}'.isNotEmpty)
                        Padding(padding: const EdgeInsets.only(top: 4), child: Text('“${p['example']}”', style: const TextStyle(fontStyle: FontStyle.italic))),
                    ]),
                  ),
                ]),
              ),
            ),
          if (l['template'] is String) ...[
            const SectionTitle('Template'),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SelectableText('${l['template']}', style: const TextStyle(height: 1.5)),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: '${l['template']}'));
                      showMessage(context, 'Template copied.');
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: const Text('Copy'),
                  ),
                ),
              ]),
            ),
          ],
          if (list('key_phrases').isNotEmpty) ...[
            const SectionTitle('Key phrases'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Column(children: [
                for (final k in list('key_phrases'))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${k['phrase']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${k['use'] ?? ''}'),
                    trailing: SpeakButton('${k['phrase']}', Lang.en, size: 34, accent: 'en-GB'),
                  ),
              ]),
            ),
          ],
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => context.push('/diplomacy/writing?kind=${it['category'] == 'note_verbale' ? 'note' : 'statement'}'),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Write your own version'),
          ),
        ];
    }
  }
}
