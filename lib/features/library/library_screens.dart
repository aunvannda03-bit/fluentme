import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/account.dart';
import '../../core/services/backend.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/fluency_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../diplomacy/diplomacy_hub.dart' show QuizBlock, cleanQuestions;
import 'pdf_tools.dart';

const libraryCategories = {
  'ielts': ('IELTS', Icons.workspace_premium_rounded),
  'vocabulary': ('Vocabulary', Icons.style_rounded),
  'note_verbale': ('Note Verbale', Icons.mail_rounded),
  'grammar': ('Grammar', Icons.rule_rounded),
  'diplomatic': ('Diplomatic Document', Icons.account_balance_rounded),
  'general': ('General Knowledge', Icons.public_rounded),
  'other': ('Others', Icons.folder_rounded),
};

const ieltsSkills = {
  'reading': ('Reading', Icons.menu_book_rounded),
  'writing': ('Writing', Icons.edit_note_rounded),
  'speaking': ('Speaking', Icons.record_voice_over_rounded),
  'listening': ('Listening', Icons.headphones_rounded),
};

/// Sub-topics of General Knowledge (used by Learn & Play: General Knowledge).
const generalTopics = {
  'world_geography': ('World Geography', Icons.travel_explore_rounded),
  'world_history': ('World History', Icons.account_balance_rounded),
  'economy_trade': ('Economy & Trade', Icons.agriculture_rounded),
  'asean': ('ASEAN', Icons.diversity_3_rounded),
  'cambodia_culture': ('Cambodia & Khmer Culture', Icons.temple_buddhist_rounded),
  'sport': ('Sport', Icons.sports_soccer_rounded),
  'logic': ('Logic & Brain Challenge', Icons.psychology_rounded),
  'administration': ('Administration', Icons.business_center_rounded),
};

/// Sub-category choices for a library type (IELTS skills or General topics).
Map<String, (String, IconData)> librarySubs(String? category) => switch (category) {
      'ielts' => ieltsSkills,
      'general' => generalTopics,
      _ => const {},
    };

String libraryTypeLabel(Map<String, dynamic> it) {
  final c = libraryCategories[it['category']]?.$1 ?? 'Others';
  final sk = librarySubs(it['category'] as String?)[it['subcategory']]?.$1;
  return sk == null ? c : '$c · $sk';
}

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

/// Text extraction never blocks the upload: if it fails, the server tries.
Future<(String, int)> _safeExtract(Uint8List bytes) async {
  try {
    return await extractPdfText(bytes);
  } catch (_) {
    return ('', 0);
  }
}

/// Reads a scanned PDF on the server with AI (OCR). Throws on failure so the
/// learner sees the server's message.
Future<String> _ocr(String id) async {
  final res = await Supabase.instance.client.functions.invoke('library-process', body: {'id': id, 'action': 'ocr'});
  final data = res.data;
  return data is Map && data['text'] is String ? data['text'] as String : '';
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
  String? _skill;
  String _q = '';
  final _search = TextEditingController();
  int _pageSize = 10;
  int _page = 0;
  bool _uploading = false;
  String _uploadStep = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _applySearch() {
    FocusScope.of(context).unfocus();
    setState(() {
      _q = _search.text;
      _page = 0;
    });
  }

  Future<void> _load() async {
    if (!Backend.signedIn) return;
    try {
      final rows = await Supabase.instance.client
          .from('library_items')
          .select('id,title,category,subcategory,description,status,published,pages,error,created_at')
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
    final details = await showModalBottomSheet<(String, String, String?, String, bool)>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => _UploadForm(fileName: f.name),
    );
    if (details == null || !mounted) return;
    final (title, category, skill, description, everyone) = details;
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
        'subcategory': ?skill,
        if (description.isNotEmpty) 'description': description,
        'file_path': path,
      }).select('id').single();
      if (mounted) setState(() => _uploadStep = 'Reading the PDF on your phone…');
      await _load();
      var (text, pageCount) = await _safeExtract(bytes);
      if (text.trim().length < 200) {
        if (mounted) setState(() => _uploadStep = 'This looks like a scanned PDF. AI is reading the scan… (up to 2 minutes)');
        text = await _ocr('${row['id']}');
      }
      if (mounted) setState(() => _uploadStep = 'Building the lesson with AI… (up to a minute)');
      await db.functions.invoke('library-process', body: {'id': row['id'], 'text': text, 'pages': pageCount});
      if (everyone) {
        await db.from('library_items').update({'published': true}).eq('id', row['id']);
        if (mounted) showMessage(context, 'Lesson ready and visible to everyone.');
      } else if (mounted) {
        showMessage(context, 'Lesson ready. Only admins can see it. Open it to make it visible to everyone.');
      }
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
    final filtered = [
      for (final it in _items ?? const <Map<String, dynamic>>[])
        if ((_cat == null || it['category'] == _cat) &&
            (librarySubs(_cat).isEmpty || _skill == null || it['subcategory'] == _skill) &&
            (q.isEmpty || '${it['title']} ${it['description'] ?? ''}'.toLowerCase().contains(q)))
          it,
    ];
    final pages = filtered.isEmpty ? 1 : (filtered.length / _pageSize).ceil();
    final page = min(max(_page, 0), pages - 1);
    final items = filtered.skip(page * _pageSize).take(_pageSize).toList();
    return PremiumPage(
      title: 'Library Resources',
      subtitle: 'Real documents turned into lessons',
      header: user == null
          ? null
          : Container(
              height: 50,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
              padding: const EdgeInsets.only(left: 16, right: 4),
              child: Row(children: [
                const Icon(Icons.search_rounded, color: Color(0xFF6B7A99)),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _applySearch(),
                    style: const TextStyle(color: AppColors.navy),
                    decoration: const InputDecoration(
                      hintText: 'Search title or description',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                    ),
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 18), shape: const StadiumBorder()),
                  onPressed: _applySearch,
                  child: const Text('Search'),
                ),
              ]),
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
          if (_uploading) Padding(padding: const EdgeInsets.only(bottom: 12), child: LoadingRow(_uploadStep)),
          // ---- filters: all on top
          Row(children: [
            Expanded(
              flex: 3,
              child: PremiumDropdown<String?>(
                label: 'Type',
                icon: Icons.category_rounded,
                value: _cat,
                items: [
                  (null, 'All types', Icons.apps_rounded),
                  for (final e in libraryCategories.entries) (e.key, e.value.$1, e.value.$2),
                ],
                onChanged: (v) => setState(() {
                  _cat = v;
                  _skill = null;
                  _page = 0;
                }),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: PremiumDropdown<int>(
                label: 'Show',
                icon: Icons.format_list_numbered_rounded,
                value: _pageSize,
                items: [for (final n in const [10, 20, 30, 50]) (n, '$n / page', Icons.format_list_numbered_rounded)],
                onChanged: (v) => setState(() {
                  _pageSize = v;
                  _page = 0;
                }),
              ),
            ),
          ]),
          if (librarySubs(_cat).isNotEmpty) ...[
            const SizedBox(height: 8),
            PremiumDropdown<String?>(
              label: _cat == 'ielts' ? 'IELTS skill' : 'Topic',
              icon: _cat == 'ielts' ? Icons.workspace_premium_rounded : Icons.public_rounded,
              value: _skill,
              items: [
                (null, _cat == 'ielts' ? 'All skills' : 'All topics', Icons.apps_rounded),
                for (final e in librarySubs(_cat).entries) (e.key, e.value.$1, e.value.$2),
              ],
              onChanged: (v) => setState(() {
                _skill = v;
                _page = 0;
              }),
            ),
          ],
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Text(
                filtered.isEmpty
                    ? 'No documents${q.isEmpty ? '' : ' for "${_q.trim()}"'}'
                    : 'Showing ${page * _pageSize + 1}–${page * _pageSize + items.length} of ${filtered.length}${q.isEmpty ? '' : ' for "${_q.trim()}"'}',
                style: TextStyle(fontWeight: FontWeight.w700, color: mutedText(context)),
              ),
            ),
            if (q.isNotEmpty)
              TextButton(
                onPressed: () => setState(() {
                  _search.clear();
                  _q = '';
                  _page = 0;
                }),
                child: const Text('Clear'),
              ),
          ]),
          const SizedBox(height: 6),
          if (_error != null) AppCard(child: Text(_error!)),
          if (_items == null && _error == null) const LoadingRow('Loading the library…'),
          if (_items != null && (_items!.isEmpty))
            AppCard(
              child: Text(
                admin
                    ? 'No documents yet. Tap "Upload PDF" to add IELTS material, vocabulary, notes verbales, grammar, diplomatic documents or general knowledge. '
                        'Upload only material you have the right to share with learners.'
                    : 'No documents here yet. The administrator will add material soon.',
                style: TextStyle(color: mutedText(context), height: 1.4),
              ),
            ),
          for (final it in items) _tile(it, admin),
          if (pages > 1) _Pager(page: page, pages: pages, onPage: (p) => setState(() => _page = p)),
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
              Text('${libraryTypeLabel(it)}${it['pages'] != null ? ' · ${it['pages']} pages' : ''}', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
              if (admin)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(spacing: 6, children: [
                    TagPill(
                      switch (status) { 'ready' => 'Lesson ready', 'processing' => 'Processing', 'failed' => 'Failed', _ => 'Uploaded' },
                      color: switch (status) { 'ready' => AppColors.success, 'failed' => AppColors.error, _ => AppColors.amber },
                      filled: false,
                    ),
                    TagPill(published ? 'Everyone' : 'Admin only', color: published ? AppColors.blue : Colors.grey, filled: false),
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
  String _cat = 'diplomatic';
  String _skill = 'reading';
  String _topic = 'world_geography';
  bool _everyone = true;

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
          if (_cat == 'ielts') ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _skill,
              decoration: const InputDecoration(labelText: 'IELTS skill'),
              items: [for (final e in ieltsSkills.entries) DropdownMenuItem(value: e.key, child: Text(e.value.$1))],
              onChanged: (v) => setState(() => _skill = v ?? 'reading'),
            ),
          ],
          if (_cat == 'general') ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _topic,
              decoration: const InputDecoration(labelText: 'General Knowledge topic'),
              items: [for (final e in generalTopics.entries) DropdownMenuItem(value: e.key, child: Text(e.value.$1))],
              onChanged: (v) => setState(() => _topic = v ?? 'world_geography'),
            ),
          ],
          if (_cat == 'general' || _cat == 'other')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_cat == 'general'
                  ? 'Questions from this document appear in Learn & Play → Quiz → General Knowledge → this topic, and its words in Hangman.'
                  : 'Its questions and words appear in Learn & Play → All (mixed).', style: TextStyle(fontSize: 12, color: mutedText(context))),
            ),
          const SizedBox(height: 8),
          TextField(controller: _desc, maxLength: 600, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Note for learners (optional)')),
          const Text('Who can see this document?', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, icon: Icon(Icons.public_rounded), label: Text('Everyone')),
              ButtonSegment(value: false, icon: Icon(Icons.lock_rounded), label: Text('Admin only')),
            ],
            selected: {_everyone},
            onSelectionChanged: (v) => setState(() => _everyone = v.first),
          ),
          const SizedBox(height: 4),
          Text(_everyone ? 'All signed-in learners can open it once the lesson is ready.' : 'Only admins can open it. You can make it visible to everyone later.',
              style: TextStyle(fontSize: 12, color: mutedText(context))),
          const SizedBox(height: 8),
          Text('Upload only documents you have the right to share. Text PDFs are fastest. Scanned PDFs (up to 14 MB) are read by AI, which takes longer.',
              style: TextStyle(fontSize: 12, color: mutedText(context))),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              final t = _title.text.trim();
              if (t.isEmpty) return;
              Navigator.pop(context, (t, _cat, _cat == 'ielts' ? _skill : (_cat == 'general' ? _topic : null), _desc.text.trim(), _everyone));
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

  Future<void> _admin(String action) async {
    final db = Supabase.instance.client;
    setState(() => _busy = true);
    try {
      switch (action) {
        case final String a when a.startsWith('topic:'):
          await db.from('library_items').update({'subcategory': a.substring(6)}).eq('id', widget.id);
        case 'publish':
          await db.from('library_items').update({'published': !(_it!['published'] == true)}).eq('id', widget.id);
        case 'process':
          final bytes = await db.storage.from('library').download('${_it!['file_path']}');
          var (text, pageCount) = await _safeExtract(bytes);
          if (text.trim().length < 200) {
            if (mounted) showMessage(context, 'Scanned PDF: AI is reading the scan. This can take up to 2 minutes.');
            text = await _ocr(widget.id);
          }
          await db.functions.invoke('library-process', body: {'id': widget.id, 'text': text, 'pages': pageCount});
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
    final lesson = it['lesson'] is Map ? Map<String, dynamic>.from(it['lesson'] as Map) : null;
    final tabs = const [('lesson', 'Lesson'), ('vocab', 'Vocabulary'), ('quiz', 'Quiz'), ('speaking', 'Speaking'), ('text', 'Full text')];
    return PremiumPage(
      title: '${it['title']}',
      subtitle: '${libraryTypeLabel(it)}${it['pages'] != null ? ' · ${it['pages']} pages' : ''}',
      children: [
        if (admin)
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Admin · status: ${it['status']} · ${it['published'] == true ? 'visible to everyone' : 'admin only'}', style: const TextStyle(fontWeight: FontWeight.w700)),
              if (it['error'] != null) Text('${it['error']}', style: const TextStyle(color: AppColors.error)),
              if (it['status'] != 'ready')
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Tap "Build lesson" first. "Make visible to everyone" turns on when the lesson is ready.', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                FilledButton.icon(
                  onPressed: _busy || it['status'] != 'ready' ? null : () => _admin('publish'),
                  icon: Icon(it['published'] == true ? Icons.lock_rounded : Icons.public_rounded),
                  label: Text(it['published'] == true ? 'Make admin only' : 'Make visible to everyone'),
                ),
                OutlinedButton.icon(onPressed: _busy ? null : () => _admin('process'), icon: const Icon(Icons.refresh_rounded), label: Text(it['status'] == 'ready' ? 'Rebuild lesson' : 'Build lesson')),
                OutlinedButton.icon(onPressed: _busy ? null : () => _admin('delete'), icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error), label: const Text('Delete')),
              ]),
              if (it['category'] == 'general') ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: generalTopics.containsKey(it['subcategory']) ? it['subcategory'] as String : null,
                  decoration: const InputDecoration(labelText: 'General Knowledge topic (Learn & Play)'),
                  hint: const Text('Choose a topic'),
                  items: [for (final e in generalTopics.entries) DropdownMenuItem(value: e.key, child: Text(e.value.$1))],
                  onChanged: _busy ? null : (v) => v == null ? null : _admin('topic:$v'),
                ),
              ],
              if (_busy) const LoadingRow('Working…'),
            ]),
          ),
        if (it['description'] is String && (it['description'] as String).isNotEmpty) ...[
          const SizedBox(height: 10),
          AppCard(child: Text('${it['description']}', style: const TextStyle(height: 1.4))),
        ],
        const SizedBox(height: 10),
        GradientButton(
          label: 'Read the PDF',
          icon: Icons.picture_as_pdf_rounded,
          onPressed: () => context.push('/library/${widget.id}/pdf', extra: it),
        ),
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
                        scenario: 'Practice based on the document "${it['title']}" (${libraryTypeLabel(it)}). Task: ${sp['prompt']}',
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
            onPressed: () => context.push(it['category'] == 'ielts' && it['subcategory'] == 'writing'
                ? '/ielts/writing'
                : '/diplomacy/writing?kind=${it['category'] == 'note_verbale' ? 'note' : 'statement'}'),
            icon: const Icon(Icons.edit_note_rounded),
            label: const Text('Write your own version'),
          ),
        ];
    }
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.page, required this.pages, required this.onPage});
  final int page, pages;
  final ValueChanged<int> onPage;
  @override
  Widget build(BuildContext context) {
    if (pages <= 1) return const SizedBox.shrink();
    final start = max(0, min(page - 2, pages - 5));
    final end = min(start + 5, pages);
    Widget btn(Widget child, int? target, {bool on = false}) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Material(
            color: on ? null : (isDark(context) ? const Color(0xFF142039) : Colors.white),
            borderRadius: BorderRadius.circular(12),
            child: Ink(
              decoration: on ? BoxDecoration(gradient: Premium.button, borderRadius: BorderRadius.circular(12)) : null,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: target == null ? null : () => onPage(target),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Center(child: DefaultTextStyle.merge(style: TextStyle(color: on ? Colors.white : null, fontWeight: FontWeight.w700), child: child)),
                ),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        btn(Icon(Icons.chevron_left_rounded, color: page == 0 ? Colors.grey : null), page == 0 ? null : page - 1),
        for (var p = start; p < end; p++) btn(Text('${p + 1}'), p, on: p == page),
        btn(Icon(Icons.chevron_right_rounded, color: page >= pages - 1 ? Colors.grey : null), page >= pages - 1 ? null : page + 1),
      ]),
    );
  }
}
