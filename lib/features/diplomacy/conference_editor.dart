import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/conference_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';

const _confKey = 'conf.types';

/// The multilateral simulations the learner sees: built-in, or their edited copy.
List<ConfType> conferenceList(AppData d) {
  final raw = d.drafts[_confKey];
  if (raw == null) return conferenceTypes;
  try {
    final j = jsonDecode(raw);
    if (j is List) {
      final saved = {for (final m in j) if (m is Map) '${m['id']}': ConfType.fromStore(m)};
      // Keep every built-in type, in order, using the edited copy when there is one.
      return [for (final t in conferenceTypes) saved[t.id] ?? t];
    }
  } catch (_) {}
  return conferenceTypes;
}

bool conferenceEdited(AppData d) => d.drafts[_confKey] != null;

void resetConferences(AppController c) => c.setDraft(_confKey, null);

/// Edits one simulation type: its card text, its situations and, in each
/// situation, the moderator and every party (add, remove, rewrite).
class ConferenceEditScreen extends ConsumerStatefulWidget {
  const ConferenceEditScreen({super.key, required this.typeId, this.scenario = 0});
  final String typeId;
  final int scenario;
  @override
  ConsumerState<ConferenceEditScreen> createState() => _ConferenceEditScreenState();
}

class _ConferenceEditScreenState extends ConsumerState<ConferenceEditScreen> {
  late Map<String, dynamic> _t;
  late int _open = widget.scenario;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    final type = conferenceList(ref.read(appProvider).data).firstWhere((t) => t.id == widget.typeId, orElse: () => conferenceTypes.first);
    _t = jsonDecode(jsonEncode(type.toStore())) as Map<String, dynamic>;
  }

  List<Map<String, dynamic>> get _scenarios => [for (final x in _t['scenarios'] as List) x as Map<String, dynamic>];

  void _changed() {
    if (!_dirty) setState(() => _dirty = true);
  }

  String? _problem() {
    if ('${_t['title']}'.trim().isEmpty) return 'Give the simulation a title.';
    if (_scenarios.isEmpty) return 'Add at least one situation.';
    for (final sc in _scenarios) {
      if ('${sc['title']}'.trim().isEmpty) return 'Every situation needs a title.';
      final seats = [for (final r in sc['roles'] as List) if ((r as Map)['moderator'] != true) r];
      if (seats.length < 2) return '"${sc['title']}" needs at least 2 parties.';
      if (seats.any((r) => '${r['name']}'.trim().isEmpty)) return 'Every party in "${sc['title']}" needs a name.';
    }
    return null;
  }

  void _save() {
    final p = _problem();
    if (p != null) {
      showMessage(context, p);
      return;
    }
    final ctrl = ref.read(appProvider.notifier);
    final list = conferenceList(ctrl.data);
    final edited = ConfType.fromStore(_t);
    ctrl.setDraft(_confKey, jsonEncode([for (final t in list) (t.id == edited.id ? edited : t).toStore()]));
    showMessage(context, 'Saved.');
    context.pop();
  }

  Future<bool> _confirmLeave() async {
    if (!_dirty) return true;
    final r = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your changes will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Keep editing')),
          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Leave')),
        ],
      ),
    );
    return r == true;
  }

  Map<String, dynamic> _blankRole(String id) => {
        'id': id,
        'name': 'Delegate of ${id.toUpperCase() == 'A' ? 'State A' : 'State ${id.toUpperCase()}'}',
        'female': confSeatIds.indexOf(id).isOdd,
        'position': '',
        'interests': '',
        'objectives': '',
        'red_lines': '',
        'preferred': '',
        'personality': '',
      };

  void _setSeats(Map<String, dynamic> sc, int n) {
    final roles = sc['roles'] as List;
    final seats = [for (final r in roles) if ((r as Map)['moderator'] != true) r];
    setState(() {
      if (n > seats.length) {
        final used = {for (final r in seats) '${(r as Map)['id']}'};
        for (var i = seats.length; i < n; i++) {
          final id = confSeatIds.firstWhere((x) => !used.contains(x));
          used.add(id);
          roles.add(_blankRole(id));
        }
      } else {
        for (final r in seats.sublist(n)) {
          roles.remove(r);
        }
      }
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) {
          setState(() => _dirty = false);
          context.pop();
        }
      },
      child: PremiumPage(
        title: 'Edit simulation',
        subtitle: 'Change any text, situation or party',
        bottom: GradientButton(label: 'Save changes', icon: Icons.save_rounded, onPressed: _save),
        children: [
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Card', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              _field(_t, 'title', 'Title', max: 80),
              _field(_t, 'description', 'Description', lines: 3, max: 400),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            const Expanded(child: Text('Situations', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
            TextButton.icon(
              onPressed: _scenarios.length >= 8
                  ? null
                  : () => setState(() {
                        (_t['scenarios'] as List).add({
                          'title': 'New situation',
                          'setting': '',
                          'objectives': <String>[],
                          'roles': [
                            {..._blankRole('chair'), 'name': 'Meeting Chair', 'moderator': true, 'female': true, 'position': 'Neutral. Runs the meeting and keeps to the agenda.', 'personality': 'Calm and procedural.'},
                            _blankRole('a'),
                            _blankRole('b'),
                            _blankRole('c'),
                          ],
                        });
                        _open = _scenarios.length - 1;
                        _dirty = true;
                      }),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add situation'),
            ),
          ]),
          for (final (i, sc) in _scenarios.indexed) _scenarioCard(i, sc),
        ],
      ),
    );
  }

  Widget _scenarioCard(int i, Map<String, dynamic> sc) {
    final open = _open == i;
    final roles = [for (final r in sc['roles'] as List) r as Map<String, dynamic>];
    final seats = [for (final r in roles) if (r['moderator'] != true) r];
    final chair = roles.where((r) => r['moderator'] == true).firstOrNull;
    return Padding(
      key: ObjectKey(sc),
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          InkWell(
            onTap: () => setState(() => _open = open ? -1 : i),
            child: Row(children: [
              Expanded(child: Text('${i + 1}. ${sc['title']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded),
            ]),
          ),
          if (open) ...[
            const SizedBox(height: 10),
            _field(sc, 'title', 'Situation title', max: 120, onChange: () => setState(() {})),
            _field(sc, 'setting', 'Scenario description', lines: 4, max: 700),
            TextFormField(
              initialValue: (sc['objectives'] as List).join('\n'),
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Meeting objectives (one per line)'),
              onChanged: (v) {
                sc['objectives'] = [for (final l in v.split('\n')) if (l.trim().isNotEmpty) l.trim()];
                _changed();
              },
            ),
            const SizedBox(height: 14),
            Row(children: [
              const Expanded(child: Text('Parties taking part', style: TextStyle(fontWeight: FontWeight.w800))),
              IconButton.outlined(onPressed: seats.length <= 2 ? null : () => _setSeats(sc, seats.length - 1), icon: const Icon(Icons.remove_rounded)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text('${seats.length}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
              IconButton.outlined(onPressed: seats.length >= confMaxSeats ? null : () => _setSeats(sc, seats.length + 1), icon: const Icon(Icons.add_rounded)),
            ]),
            Text('From 2 to $confMaxSeats parties, plus the AI moderator. You play one of them; AI plays the others.', style: TextStyle(fontSize: 12, color: mutedText(context))),
            const SizedBox(height: 8),
            if (chair != null) _roleCard(chair, moderator: true),
            for (final r in seats) _roleCard(r, onDelete: seats.length > 2 ? () => setState(() {
                  (sc['roles'] as List).remove(r);
                  _dirty = true;
                }) : null),
            const SizedBox(height: 6),
            if (_scenarios.length > 1)
              TextButton.icon(
                onPressed: () => setState(() {
                  (_t['scenarios'] as List).removeAt(i);
                  _open = -1;
                  _dirty = true;
                }),
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                label: const Text('Delete this situation', style: TextStyle(color: AppColors.error)),
              ),
          ],
        ]),
      ),
    );
  }

  Widget _roleCard(Map<String, dynamic> r, {bool moderator = false, VoidCallback? onDelete}) => Padding(
        key: ObjectKey(r),
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          decoration: BoxDecoration(border: Border.all(color: AppColors.blue.withValues(alpha: 0.2)), borderRadius: BorderRadius.circular(14)),
          child: ExpansionTile(
            shape: const Border(),
            leading: CircleAvatar(
              radius: 15,
              backgroundColor: moderator ? AppColors.amber : AppColors.blue,
              child: Text(moderator ? 'M' : '${r['id']}'.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
            ),
            title: Text('${r['name']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
            subtitle: Text(moderator ? 'AI moderator (chairs the meeting)' : 'Party ${'${r['id']}'.toUpperCase()}', style: const TextStyle(fontSize: 12)),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: [
              _field(r, 'name', moderator ? 'Moderator title' : 'Name / role', max: 100, onChange: () => setState(() {})),
              _field(r, 'position', 'Diplomatic position', lines: 2),
              _field(r, 'interests', 'National or institutional interests', lines: 2),
              _field(r, 'objectives', 'Negotiation objectives', lines: 2),
              _field(r, 'red_lines', 'Red lines', lines: 2),
              _field(r, 'preferred', 'Preferred outcome', lines: 2),
              _field(r, 'personality', 'Diplomatic personality', lines: 2, max: 200),
              Row(children: [
                const Text('Voice: '),
                ChoiceChip(label: const Text('Female'), selected: r['female'] == true, onSelected: (_) => setState(() {
                      r['female'] = true;
                      _dirty = true;
                    })),
                const SizedBox(width: 6),
                ChoiceChip(label: const Text('Male'), selected: r['female'] != true, onSelected: (_) => setState(() {
                      r['female'] = false;
                      _dirty = true;
                    })),
                const Spacer(),
                if (onDelete != null) IconButton(tooltip: 'Remove this party', onPressed: onDelete, icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error)),
              ]),
            ],
          ),
        ),
      );

  Widget _field(Map<String, dynamic> m, String key, String label, {int lines = 1, int max = 300, VoidCallback? onChange}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextFormField(
          initialValue: '${m[key] ?? ''}',
          minLines: lines,
          maxLines: lines == 1 ? 1 : lines + 3,
          maxLength: max,
          decoration: InputDecoration(labelText: label, counterText: ''),
          onChanged: (v) {
            m[key] = v;
            _changed();
            onChange?.call();
          },
        ),
      );
}
