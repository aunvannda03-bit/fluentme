import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/backend.dart';
import '../../data/app_controller.dart';
import '../../shared/widgets/common.dart';
import 'library_screens.dart' show libraryTypeLabel;

const _cream = Color(0xFFF7F5EF);
const _green = Color(0xFF1F7A4D);

/// In-app PDF reader: document card, page box, zoom, full screen, download,
/// previous/next page, bookmark and table of contents.
class LibraryPdfScreen extends ConsumerStatefulWidget {
  const LibraryPdfScreen({super.key, required this.id, this.item});
  final String id;
  final Map<String, dynamic>? item;
  @override
  ConsumerState<LibraryPdfScreen> createState() => _LibraryPdfScreenState();
}

class _LibraryPdfScreenState extends ConsumerState<LibraryPdfScreen> {
  final _controller = PdfViewerController();
  final _pageBox = TextEditingController(text: '1');
  Map<String, dynamic>? _item;
  Uint8List? _bytes;
  PdfDocument? _doc;
  String? _error;
  int _page = 1;
  int _pages = 0;
  double? _baseZoom;
  double _zoom = 1;
  bool _full = false;

  String get _bmKey => 'pdf.bookmark.${widget.id}';

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _load();
  }

  @override
  void dispose() {
    _pageBox.dispose();
    _doc?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!Backend.signedIn) {
      setState(() => _error = 'Please sign in to read this document.');
      return;
    }
    try {
      final db = Supabase.instance.client;
      _item ??= await db.from('library_items').select('id,title,category,subcategory,description,file_path,pages,created_at').eq('id', widget.id).single();
      final bytes = await db.storage.from('library').download('${_item!['file_path']}');
      await pdfrxFlutterInitialize();
      final doc = await PdfDocument.openData(Uint8List.fromList(bytes), sourceName: 'thumb-${widget.id}');
      if (!mounted) {
        await doc.dispose();
        return;
      }
      setState(() {
        _bytes = bytes;
        _doc = doc;
        _pages = doc.pages.length;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'This PDF could not be opened. Check your connection and try again.');
    }
  }

  void _onChange() {
    if (!mounted || !_controller.isReady) return;
    final p = _controller.pageNumber ?? _page;
    final z = _controller.currentZoom;
    if (p != _page || z != _zoom) {
      setState(() {
        _page = p;
        _zoom = z;
      });
      if (_pageBox.text != '$p') _pageBox.text = '$p';
    }
  }

  Future<void> _go(int p) async {
    if (!_controller.isReady || _pages == 0) return;
    final target = p.clamp(1, _pages);
    await _controller.goToPage(pageNumber: target);
    _pageBox.text = '$target';
  }

  Future<void> _download() async {
    try {
      final url = await Supabase.instance.client.storage.from('library').createSignedUrl('${_item!['file_path']}', 600);
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) showMessage(context, 'Could not start the download.');
    }
  }

  void _bookmark() {
    final ctrl = ref.read(appProvider.notifier);
    final saved = int.tryParse(ctrl.data.drafts[_bmKey] ?? '');
    if (saved == _page) {
      ctrl.setDraft(_bmKey, null);
      showMessage(context, 'Bookmark removed.');
    } else {
      ctrl.setDraft(_bmKey, '$_page');
      showMessage(context, 'Page $_page saved. Tap "Saved" again later to jump back.');
    }
  }

  Future<void> _contents() async {
    final doc = _doc;
    if (doc == null) return;
    List<PdfOutlineNode> outline = const [];
    try {
      outline = await doc.loadOutline();
    } catch (_) {}
    if (!mounted) return;
    final saved = int.tryParse(ref.read(appProvider).data.drafts[_bmKey] ?? '');
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (c, scroll) => ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), children: [
          const Text('Contents', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          if (saved != null)
            ListTile(
              leading: const Icon(Icons.bookmark_rounded, color: _green),
              title: Text('Saved page $saved'),
              onTap: () {
                Navigator.pop(c);
                _go(saved);
              },
            ),
          if (outline.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text('This PDF has no table of contents. Jump to a page:', style: TextStyle(color: mutedText(c))),
            ),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var p = 1; p <= _pages; p++)
                ActionChip(
                  label: Text('$p'),
                  backgroundColor: p == _page ? _green.withValues(alpha: 0.15) : null,
                  onPressed: () {
                    Navigator.pop(c);
                    _go(p);
                  },
                ),
            ]),
          ] else
            for (final (node, depth) in _flatten(outline))
              ListTile(
                contentPadding: EdgeInsets.only(left: 8.0 + depth * 18),
                dense: depth > 0,
                title: Text(node.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () {
                  Navigator.pop(c);
                  _controller.goToDest(node.dest);
                },
              ),
        ]),
      ),
    );
  }

  static List<(PdfOutlineNode, int)> _flatten(List<PdfOutlineNode> nodes, [int depth = 0]) => [
        for (final n in nodes) ...[(n, depth), if (depth < 2) ..._flatten(n.children, depth + 1)],
      ];

  void _info() {
    final it = _item!;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${it['title']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('${libraryTypeLabel(it)} · $_pages pages · ${_size()}'),
            if (it['description'] is String && (it['description'] as String).isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${it['description']}', style: TextStyle(color: mutedText(c), height: 1.4)),
            ],
          ]),
        ),
      ),
    );
  }

  String _size() {
    final b = _bytes?.length ?? 0;
    return b >= 1024 * 1024 ? '${(b / 1024 / 1024).toStringAsFixed(1)} MB' : '${(b / 1024).round()} KB';
  }

  String _date() {
    final d = DateTime.tryParse('${_item?['created_at'] ?? ''}')?.toLocal();
    if (d == null) return '';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final card = dark ? const Color(0xFF142039) : Colors.white;
    final saved = ref.watch(appProvider.select((s) => s.data.drafts[_bmKey]));
    final bytes = _bytes;
    final zoomPct = _baseZoom == null ? 100 : (100 * _zoom / _baseZoom!).round();
    BoxDecoration box() => BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: dark ? const Color(0xFF24324F) : const Color(0xFFE7E2D6)),
        );

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0A1222) : _cream,
      appBar: _full
          ? null
          : AppBar(
              backgroundColor: dark ? const Color(0xFF0A1222) : _cream,
              surfaceTintColor: Colors.transparent,
              title: const Text('PDF Viewer', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
      body: SafeArea(
        child: _error != null
            ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
            : bytes == null || _item == null
                ? const Center(child: LoadingRow('Opening the PDF…'))
                : Column(children: [
                    if (!_full) ...[
                      // ---- document card
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                        padding: const EdgeInsets.all(14),
                        decoration: box(),
                        child: Row(children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: 64,
                              height: 84,
                              color: Colors.white,
                              child: _doc == null ? const Icon(Icons.picture_as_pdf_rounded) : PdfPageView(document: _doc!, pageNumber: 1, maximumDpi: 72),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${_item!['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, height: 1.2)),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: const Color(0xFFC0392B), borderRadius: BorderRadius.circular(6)),
                                child: const Text('PDF', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                              ),
                              const SizedBox(height: 4),
                              Text([_size(), if (_date().isNotEmpty) _date(), '$_pages pages'].join(' • '),
                                  style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                            ]),
                          ),
                          IconButton(onPressed: _info, icon: const Icon(Icons.info_outline_rounded)),
                        ]),
                      ),
                    ],
                    // ---- toolbar
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: box(),
                      child: Row(children: [
                        SizedBox(
                          width: 54,
                          height: 40,
                          child: TextField(
                            controller: _pageBox,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            onSubmitted: (v) => _go(int.tryParse(v) ?? _page),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                            decoration: InputDecoration(
                              contentPadding: EdgeInsets.zero,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDDD6C6))),
                            ),
                          ),
                        ),
                        Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Text('/ $_pages', style: TextStyle(color: mutedText(context)))),
                        const Spacer(),
                        _circle(Icons.remove_rounded, () => _controller.isReady ? _controller.zoomDown() : null),
                        SizedBox(width: 56, child: Text('$zoomPct%', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800))),
                        _circle(Icons.add_rounded, () => _controller.isReady ? _controller.zoomUp() : null),
                        const Spacer(),
                        IconButton(
                          tooltip: _full ? 'Exit full screen' : 'Full screen',
                          onPressed: () => setState(() => _full = !_full),
                          icon: Icon(_full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded),
                        ),
                        IconButton(tooltip: 'Download', onPressed: _download, icon: const Icon(Icons.download_rounded)),
                      ]),
                    ),
                    // ---- pages
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(color: dark ? const Color(0xFF1B2740) : const Color(0xFFEDE9DF), borderRadius: BorderRadius.circular(20)),
                        clipBehavior: Clip.antiAlias,
                        child: PdfViewer.data(
                          bytes,
                          sourceName: 'library-${widget.id}',
                          controller: _controller,
                          params: PdfViewerParams(
                            backgroundColor: dark ? const Color(0xFF1B2740) : const Color(0xFFEDE9DF),
                            onViewerReady: (doc, controller) {
                              setState(() {
                                _baseZoom = controller.currentZoom;
                                _zoom = controller.currentZoom;
                              });
                              controller.addListener(_onChange);
                            },
                            onPageChanged: (p) {
                              if (p == null || !mounted) return;
                              setState(() => _page = p);
                              _pageBox.text = '$p';
                            },
                          ),
                        ),
                      ),
                    ),
                    // ---- previous / next
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Row(children: [
                        Expanded(child: _navButton(Icons.chevron_left_rounded, 'Previous', _page > 1 ? () => _go(_page - 1) : null, leading: true)),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: _green.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20)),
                          child: Text('$_page / $_pages', style: const TextStyle(fontWeight: FontWeight.w800, color: _green)),
                        ),
                        Expanded(child: _navButton(Icons.chevron_right_rounded, 'Next', _page < _pages ? () => _go(_page + 1) : null)),
                      ]),
                    ),
                    if (!_full)
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        decoration: box(),
                        child: Row(children: [
                          _bottom(saved == '$_page' ? Icons.bookmark_added_rounded : Icons.bookmark_add_outlined, 'Saved', () {
                            final s = int.tryParse(saved ?? '');
                            if (s != null && s != _page) {
                              _go(s);
                            } else {
                              _bookmark();
                            }
                          }, active: saved != null),
                          _divider(),
                          _bottom(Icons.school_rounded, 'Lesson', () => context.pop()),
                          _divider(),
                          _bottom(Icons.format_list_bulleted_rounded, 'Contents', _contents),
                        ]),
                      ),
                  ]),
      ),
    );
  }

  Widget _circle(IconData icon, VoidCallback onTap) => Material(
        shape: const CircleBorder(side: BorderSide(color: Color(0xFFDDD6C6))),
        color: Colors.transparent,
        child: InkWell(customBorder: const CircleBorder(), onTap: onTap, child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 20))),
      );

  Widget _navButton(IconData icon, String label, VoidCallback? onTap, {bool leading = false}) => Material(
        color: _green.withValues(alpha: onTap == null ? 0.03 : 0.08),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Container(
            height: 50,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: _green.withValues(alpha: 0.25))),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (leading) Icon(icon, color: onTap == null ? Colors.grey : _green),
              Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: onTap == null ? Colors.grey : _green)),
              if (!leading) Icon(icon, color: onTap == null ? Colors.grey : _green),
            ]),
          ),
        ),
      );

  Widget _bottom(IconData icon, String label, VoidCallback onTap, {bool active = false}) => Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(children: [
              Icon(icon, color: active ? _green : null),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(fontSize: 12.5)),
            ]),
          ),
        ),
      );

  Widget _divider() => Container(width: 1, height: 40, color: const Color(0xFFE7E2D6));
}
