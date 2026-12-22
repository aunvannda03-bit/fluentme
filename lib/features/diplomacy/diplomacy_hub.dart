import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/conference_content.dart';
import '../../data/content/diplomacy_content.dart';
import '../../data/content/fluency_content.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';
import '../home/home_screen.dart';
import 'conference_editor.dart';
import 'conference_screen.dart';

/// Label prefix for every diplomacy activity in the learning log, so the
/// competency analytics can find them.
const dipLabel = 'Diplomacy';

/// Diplomatic English Academy: the ten sections of the module.
class DiplomacyHubScreen extends ConsumerWidget {
  const DiplomacyHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final saved = d.en.custom.where((w) => dipTerms.any((t) => t.term == w.word)).length;
    final sections = [
      (Icons.account_balance_rounded, const Color(0xFF1B3F86), 'Diplomatic English Academy', 'Formal register with the Diplomatic English Coach', '/fluency?topic=diplomatic'),
      (Icons.menu_book_rounded, AppColors.vocabulary, 'Diplomatic Dictionary', 'Diplomacy, UN, geopolitics, trade and policy · ${dipTerms.length} terms · $saved saved', '/diplomacy/vocab'),
      (Icons.travel_explore_rounded, const Color(0xFF0FA3B1), 'Geopolitics & International Affairs Research Lab', 'Read, analyse, debate and write', '/diplomacy/lab'),
      (Icons.handshake_rounded, const Color(0xFFE0442B), 'Diplomatic Speaking & Negotiation Simulator', 'UN meetings, trade talks, press conferences', '/diplomacy/simulator'),
      (Icons.description_rounded, const Color(0xFFB7791F), 'Diplomatic Writing & Policy Briefs', 'Briefs, statements, letters and summaries', '/diplomacy/writing'),
      (Icons.workspace_premium_rounded, const Color(0xFFD93A3A), 'IELTS Academic Practice', 'All four skills; international-affairs themes', '/ielts'),
      (Icons.local_library_rounded, const Color(0xFF0E7C86), 'Library Resources', 'Real templates: notes verbales, press conferences, speeches', '/library'),
      (Icons.sports_esports_rounded, const Color(0xFFE0442B), 'Learn & Play', 'Quiz and Hangman', '/games'),
      (Icons.event_note_rounded, const Color(0xFF7B4FE0), 'Daily Learning Plan', 'Fit diplomacy into your 30 English minutes', '/diplomacy/plan'),
      (Icons.insights_rounded, const Color(0xFF0E7C86), 'Progress & Competency Analytics', 'Your diplomatic English skills', '/diplomacy/progress'),
    ];
    return PremiumPage(
      title: 'Diplomatic English',
      subtitle: 'Professional British English for diplomacy, the UN, geopolitics and trade',
      children: [
        PremiumCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(children: [
            for (var i = 0; i < sections.length; i++)
              MenuRow(
                icon: sections[i].$1,
                color: sections[i].$2,
                title: '${i + 1}. ${sections[i].$3}',
                subtitle: sections[i].$4,
                onTap: () => context.push(sections[i].$5),
              ),
          ]),
        ),
        const SectionTitle('AI teachers'),
        const TeacherStrip(),
        const SizedBox(height: 14),
        Text(
          'Definitions in FluentMe are written for learners and are not official UN or WTO definitions. '
          'Each term links to UNTERM or the WTO Glossary so you can check the official wording.',
          style: TextStyle(fontSize: 12, color: mutedText(context), height: 1.4),
        ),
      ],
    );
  }
}

/// The seven diplomacy-related AI teacher roles.
const teacherRoleIds = ['diplomatic', 'un', 'geopolitics', 'trade', 'ielts', 'dip_negotiation', 'policy'];
const teacherRoleNames = {
  'diplomatic': 'Diplomatic English Coach',
  'un': 'UN Terminology Tutor',
  'geopolitics': 'Geopolitics Research Tutor',
  'trade': 'International Trade Expert Tutor',
  'ielts': 'IELTS Academic Examiner',
  'dip_negotiation': 'Diplomatic Negotiation Partner',
  'policy': 'Policy Writing Coach',
};

class TeacherStrip extends StatelessWidget {
  const TeacherStrip({super.key});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 128,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final id in teacherRoleIds)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: SizedBox(
                width: 132,
                child: AppCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => context.push('/fluency?topic=$id'),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: topicById(id).color.withValues(alpha: 0.14),
                      child: Icon(topicById(id).icon, color: topicById(id).color, size: 22),
                    ),
                    const Spacer(),
                    Text(teacherRoleNames[id]!, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, height: 1.2)),
                  ]),
                ),
              ),
            ),
        ]),
      );
}

// ---------------------------------------------------------------------------
// Simulator

/// Scenarios the learner sees: the built-in list, or their own edited copy.
List<SimScenario> simList(AppData d) {
  final raw = d.drafts[_simKey];
  if (raw == null) return simScenarios;
  try {
    final j = jsonDecode(raw);
    if (j is List) return [for (final m in j) if (m is Map) _simFrom(m)];
  } catch (_) {}
  return simScenarios;
}

const _simKey = 'sim.scenarios';

IconData _simIcon(String topicId) => switch (topicId) {
      'un' => Icons.groups_rounded,
      'trade' => Icons.directions_boat_rounded,
      'policy' => Icons.description_rounded,
      'dip_negotiation' => Icons.crisis_alert_rounded,
      'geopolitics' => Icons.travel_explore_rounded,
      'ielts' => Icons.record_voice_over_rounded,
      _ => Icons.handshake_rounded,
    };

SimScenario _simFrom(Map m) {
  final topic = teacherRoleIds.contains(m['topic']) ? '${m['topic']}' : 'diplomatic';
  return SimScenario('${m['title'] ?? 'My scenario'}', topic, '${m['setting'] ?? ''}', '${m['you'] ?? ''}', '${m['ai'] ?? ''}', _simIcon(topic));
}

Map<String, String> _simTo(SimScenario s) => {'title': s.title, 'topic': s.topicId, 'setting': s.setting, 'you': s.yourRole, 'ai': s.partner};

class SimulatorScreen extends ConsumerWidget {
  const SimulatorScreen({super.key});

  void _save(WidgetRef ref, List<SimScenario> list) =>
      ref.read(appProvider.notifier).setDraft(_simKey, jsonEncode([for (final s in list) _simTo(s)]));

  Future<void> _edit(BuildContext context, WidgetRef ref, List<SimScenario> list, int? index) async {
    final sc = index == null ? null : list[index];
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => _ScenarioForm(initial: sc, canDelete: index != null),
    );
    if (result == null) return;
    final next = [...list];
    if (result == 'delete' && index != null) {
      next.removeAt(index);
    } else if (result is SimScenario) {
      if (index == null) {
        next.add(result);
      } else {
        next[index] = result;
      }
    }
    _save(ref, next);
  }

  Future<void> _start(BuildContext context, WidgetRef ref, SimScenario sc) async {
    var voice = true;
    var minutes = 10;
    var level = 'advanced';
    final go = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sc.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(sc.setting, style: TextStyle(color: mutedText(c), height: 1.4)),
              const SizedBox(height: 10),
              _kv(c, 'You play', sc.yourRole),
              _kv(c, 'AI plays', sc.partner),
              _kv(c, 'AI teacher', teacherRoleNames[sc.topicId] ?? 'Diplomatic English Coach'),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                ChoiceChip(label: const Text('Voice conversation'), selected: voice, onSelected: (_) => set(() => voice = true)),
                ChoiceChip(label: const Text('Text and voice chat'), selected: !voice, onSelected: (_) => set(() => voice = false)),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in const [5, 10, 15, 30]) ChoiceChip(label: Text('$m min'), selected: minutes == m, onSelected: (_) => set(() => minutes = m)),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (v, l) in const [('intermediate', 'Intermediate'), ('advanced', 'Advanced')])
                  ChoiceChip(label: Text(l), selected: level == v, onSelected: (_) => set(() => level = v)),
              ]),
              const SizedBox(height: 16),
              GradientButton(label: 'Begin simulation', icon: Icons.play_arrow_rounded, onPressed: () => Navigator.pop(c, true)),
              const SizedBox(height: 6),
              Text('Tap "Feedback" at any time for a report on grammar, vocabulary, tone, fluency, clarity and persuasiveness.',
                  style: TextStyle(fontSize: 12, color: mutedText(c))),
            ]),
          ),
        ),
      ),
    );
    if (go != true || !context.mounted) return;
    final cfg = FluencyConfig(
      topicId: sc.topicId,
      mode: FluencyMode.roleplay,
      teacher: 'professional',
      level: level,
      minutes: minutes,
      accent: ref.read(appProvider).data.profile.accent,
      scenario: sc.brief,
    );
    context.push(voice ? '/voice' : '/fluency/session', extra: cfg);
  }

  /// Multilateral conference: choose a scenario and a seat, then start.
  Future<void> _startConference(BuildContext context, WidgetRef ref, ConfType type) async {
    if (type.scenarios.isEmpty) return;
    var sc = type.scenarios.first;
    var me = sc.seats.first;
    var parties = sc.seats.length;
    var voice = true;
    var minutes = 15;
    var level = 'advanced';
    Widget head(BuildContext c, String text, String editLabel) => Row(children: [
          Expanded(child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800))),
          TextButton.icon(
            onPressed: () => Navigator.pop(c, 'edit'),
            icon: const Icon(Icons.edit_rounded, size: 18),
            label: Text(editLabel),
          ),
        ]);
    final go = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9,
          maxChildSize: 0.95,
          builder: (c, scroll) => ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
            Text(type.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(type.description, style: TextStyle(color: mutedText(c), height: 1.4)),
            const SizedBox(height: 14),
            head(c, '1. Choose the situation', 'Edit'),
            const SizedBox(height: 6),
            for (final x in type.scenarios)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => set(() {
                    sc = x;
                    me = x.seats.first;
                    parties = x.seats.length;
                  }),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(sc == x ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: AppColors.blue),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(x.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                        if (sc == x) ...[
                          const SizedBox(height: 4),
                          Text(x.setting, style: TextStyle(fontSize: 13, color: mutedText(c), height: 1.35)),
                          const SizedBox(height: 4),
                          Text('Objectives: ${x.objectives.join(' · ')}', style: TextStyle(fontSize: 12.5, color: mutedText(c), height: 1.35)),
                        ],
                      ]),
                    ),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            head(c, '2. Choose your role', 'Edit roles'),
            if (sc.seats.length > 2) ...[
              Text('Parties taking part', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: mutedText(c))),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (var n = 2; n <= sc.seats.length; n++)
                  ChoiceChip(
                    label: Text('$n'),
                    selected: parties == n,
                    onSelected: (_) => set(() {
                      parties = n;
                      if (!sc.seats.take(n).contains(me)) me = sc.seats.first;
                    }),
                  ),
              ]),
              const SizedBox(height: 8),
            ],
            Text('You control this seat. AI plays every other participant, and the ${sc.moderator.name} (AI) chairs the meeting.',
                style: TextStyle(fontSize: 12.5, color: mutedText(c))),
            const SizedBox(height: 6),
            for (final r in sc.seats.take(parties))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Material(
                  color: me == r ? AppColors.blue.withValues(alpha: 0.1) : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => set(() => me = r),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        CircleAvatar(radius: 14, backgroundColor: me == r ? AppColors.blue : Colors.grey.shade400, child: Text(r.id.toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12))),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            if (me == r) Text(r.position, style: TextStyle(fontSize: 12.5, color: mutedText(c), height: 1.35)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(label: const Text('Voice conversation'), selected: voice, onSelected: (_) => set(() => voice = true)),
              ChoiceChip(label: const Text('Text and voice chat'), selected: !voice, onSelected: (_) => set(() => voice = false)),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in const [10, 15, 20, 30]) ChoiceChip(label: Text('$m min'), selected: minutes == m, onSelected: (_) => set(() => minutes = m)),
            ]),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (v, l) in const [('intermediate', 'Intermediate'), ('advanced', 'Advanced')])
                ChoiceChip(label: Text(l), selected: level == v, onSelected: (_) => set(() => level = v)),
            ]),
            const SizedBox(height: 16),
            GradientButton(label: 'Open the meeting', icon: Icons.play_arrow_rounded, onPressed: () => Navigator.pop(c, true)),
            const SizedBox(height: 6),
            Text('Each AI delegation has its own interests and red lines and will not simply agree with you. Address one participant with the "To:" chips.',
                style: TextStyle(fontSize: 12, color: mutedText(c))),
          ]),
        ),
      ),
    );
    if (!context.mounted) return;
    if (go == 'edit') {
      final i = type.scenarios.indexOf(sc);
      await context.push('/diplomacy/conference/edit', extra: (type.id, i < 0 ? 0 : i));
      return;
    }
    if (go != true) return;
    context.push('/diplomacy/conference', extra: ConferenceConfig(type: type, scenario: sc.withSeats(parties, keep: me), me: me, voice: voice, minutes: minutes, level: level));
  }

  static Widget _kv(BuildContext c, String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: '$k: ', style: const TextStyle(fontWeight: FontWeight.w700)),
          TextSpan(text: v),
        ])),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ai = ref.watch(aiServiceProvider);
    final d = ref.watch(appProvider).data;
    final list = simList(d);
    final edited = d.drafts[_simKey] != null;
    return PremiumPage(
      title: 'Negotiation Simulator',
      subtitle: 'Role-play real diplomatic situations by voice or text',
      bottom: GradientButton(label: 'Add topic', icon: Icons.add_rounded, onPressed: () => _edit(context, ref, list, null)),
      children: [
        if (!ai.available) ...[AiUnavailableCard(ai.unavailableReason ?? ''), const SizedBox(height: 12)],
        for (final (i, sc) in list.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              onTap: ai.available ? () => _start(context, ref, sc) : null,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(gradient: Premium.button, borderRadius: BorderRadius.circular(14)),
                  child: Icon(sc.icon, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(sc.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(sc.setting, style: TextStyle(fontSize: 14, color: mutedText(context), height: 1.4)),
                    const SizedBox(height: 6),
                    Text('You: ${sc.yourRole}', style: const TextStyle(fontSize: 13, height: 1.35)),
                    Text('AI: ${sc.partner}', style: const TextStyle(fontSize: 13, height: 1.35)),
                  ]),
                ),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => _edit(context, ref, list, i),
                  icon: const Icon(Icons.edit_rounded, color: AppColors.blue),
                ),
              ]),
            ),
          ),
        const SizedBox(height: 4),
        const SectionTitle('Multilateral & crisis simulations'),
        for (final t in conferenceList(d))
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
              onTap: ai.available ? () => _startConference(context, ref, t) : null,
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(gradient: Premium.button, borderRadius: BorderRadius.circular(14)),
                  child: Icon(t.icon, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(t.description, style: TextStyle(fontSize: 14, color: mutedText(context), height: 1.4)),
                    const SizedBox(height: 6),
                    Text('Situations: ${t.scenarios.map((s) => s.title.split(':').first).join(' · ')}', style: const TextStyle(fontSize: 13, height: 1.35)),
                    Text('You: choose your seat · AI: the other parties + moderator', style: const TextStyle(fontSize: 13, height: 1.35)),
                  ]),
                ),
                IconButton(
                  tooltip: 'Edit',
                  onPressed: () => context.push('/diplomacy/conference/edit', extra: (t.id, 0)),
                  icon: const Icon(Icons.edit_rounded, color: AppColors.blue),
                ),
              ]),
            ),
          ),
        if (conferenceEdited(d))
          TextButton.icon(
            onPressed: () => resetConferences(ref.read(appProvider.notifier)),
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Restore the original multilateral simulations'),
          ),
        if (edited)
          TextButton.icon(
            onPressed: () => ref.read(appProvider.notifier).setDraft(_simKey, null),
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Restore the original scenarios'),
          ),
      ],
    );
  }
}

class _ScenarioForm extends StatefulWidget {
  const _ScenarioForm({this.initial, required this.canDelete});
  final SimScenario? initial;
  final bool canDelete;
  @override
  State<_ScenarioForm> createState() => _ScenarioFormState();
}

class _ScenarioFormState extends State<_ScenarioForm> {
  late final _title = TextEditingController(text: widget.initial?.title ?? '');
  late final _setting = TextEditingController(text: widget.initial?.setting ?? '');
  late final _you = TextEditingController(text: widget.initial?.yourRole ?? '');
  late final _ai = TextEditingController(text: widget.initial?.partner ?? '');
  late String _topic = widget.initial?.topicId ?? 'diplomatic';

  @override
  void dispose() {
    for (final c in [_title, _setting, _you, _ai]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.initial == null ? 'Add your topic' : 'Edit scenario', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(controller: _title, maxLength: 80, decoration: const InputDecoration(labelText: 'Title', hintText: 'e.g. ASEAN foreign ministers\' meeting')),
            TextField(
              controller: _setting,
              maxLength: 400,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Situation and information', hintText: 'What is happening, what is being discussed, key facts or goals'),
            ),
            TextField(controller: _you, maxLength: 150, decoration: const InputDecoration(labelText: 'You play', hintText: 'e.g. Cambodia\'s delegate')),
            TextField(controller: _ai, maxLength: 150, decoration: const InputDecoration(labelText: 'AI plays', hintText: 'e.g. the Chair and other delegates')),
            DropdownButtonFormField<String>(
              initialValue: _topic,
              decoration: const InputDecoration(labelText: 'AI teacher style'),
              items: [for (final id in teacherRoleIds) DropdownMenuItem(value: id, child: Text(teacherRoleNames[id]!))],
              onChanged: (v) => setState(() => _topic = v ?? 'diplomatic'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (_title.text.trim().isEmpty || _setting.text.trim().isEmpty) {
                  showMessage(context, 'Add a title and describe the situation.');
                  return;
                }
                Navigator.pop(
                  context,
                  SimScenario(
                    _title.text.trim(),
                    _topic,
                    _setting.text.trim(),
                    _you.text.trim().isEmpty ? 'a diplomat' : _you.text.trim(),
                    _ai.text.trim().isEmpty ? 'your counterpart' : _ai.text.trim(),
                    _simIcon(_topic),
                  ),
                );
              },
              child: const Text('Save'),
            ),
            if (widget.canDelete)
              TextButton.icon(
                onPressed: () => Navigator.pop(context, 'delete'),
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                label: const Text('Delete this scenario', style: TextStyle(color: AppColors.error)),
              ),
          ]),
        ),
      );
}

// ---------------------------------------------------------------------------
// Session feedback (shared by chat and voice sessions)

Future<void> showSessionFeedback(BuildContext context, WidgetRef ref, {required String topicId, String? scenario, required List<String> learnerTurns, required bool spoken}) async {
  if (learnerTurns.length < 2) {
    showMessage(context, 'Say a little more first: feedback needs at least two of your turns.');
    return;
  }
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (c, scroll) => _FeedbackSheet(scroll: scroll, topicId: topicId, scenario: scenario, turns: learnerTurns, spoken: spoken),
    ),
  );
}

class _FeedbackSheet extends ConsumerStatefulWidget {
  const _FeedbackSheet({required this.scroll, required this.topicId, required this.scenario, required this.turns, required this.spoken});
  final ScrollController scroll;
  final String topicId;
  final String? scenario;
  final List<String> turns;
  final bool spoken;
  @override
  ConsumerState<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends ConsumerState<_FeedbackSheet> {
  Map<String, dynamic>? _r;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await ref.read(aiServiceProvider).run(
        AiTask.sessionFeedback,
        {
          'topic_id': widget.topicId,
          'scenario': ?widget.scenario,
          'turns': widget.turns.take(30).toList(),
          'spoken': widget.spoken,
          'en_level': ref.read(appProvider).data.profile.enLevel,
        },
        validate: (j) => j['criteria'] is List && (j['criteria'] as List).length >= 4,
      );
      if (!mounted) return;
      setState(() => _r = r);
      final weak = [
        for (final c in (r['criteria'] as List))
          if (c is Map && c['rating'] is num && (c['rating'] as num) <= 2 && c['name'] is String) '${c['name']}'.toLowerCase(),
      ];
      ref.read(appProvider.notifier).noteWeaknesses(Lang.en, weak);
    } on AiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;
    return ListView(controller: widget.scroll, padding: const EdgeInsets.fromLTRB(20, 0, 20, 28), children: [
      const Text('Session feedback', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(
        widget.spoken
            ? 'Based on the words your phone recognised. Pronunciation notes are limited to what speech recognition shows.'
            : 'Based on your typed and spoken messages. Pronunciation is not assessed from text.',
        style: TextStyle(fontSize: 12.5, color: mutedText(context)),
      ),
      const SizedBox(height: 8),
      const Align(alignment: Alignment.centerLeft, child: SourceBadge(ScoreSource.aiEstimate)),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 16), child: AiUnavailableCard(_error!)),
      if (r == null && _error == null) const LoadingRow('Your coach is reviewing the conversation…'),
      if (r != null) ...[
        const SizedBox(height: 12),
        if (r['summary'] is String) Text(r['summary'] as String, style: const TextStyle(height: 1.45)),
        const SizedBox(height: 12),
        for (final c in r['criteria'] as List)
          if (c is Map)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('${c['name']}', style: const TextStyle(fontWeight: FontWeight.w700))),
                  for (var i = 1; i <= 5; i++)
                    Icon(Icons.circle, size: 10, color: i <= ((c['rating'] as num?) ?? 0) ? AppColors.blue : AppColors.blue.withValues(alpha: 0.15)),
                ]),
                const SizedBox(height: 2),
                Text('${c['comment'] ?? ''}', style: TextStyle(color: mutedText(context), fontSize: 13.5, height: 1.35)),
              ]),
            ),
        if (r['strengths'] is List) _list('Strengths', r['strengths'] as List, Icons.thumb_up_alt_rounded, AppColors.success),
        if (r['improvements'] is List) _list('Work on', r['improvements'] as List, Icons.trending_up_rounded, AppColors.amber),
        if (r['phrases'] is List && (r['phrases'] as List).isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Useful phrases', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          for (final p in r['phrases'] as List)
            if (p is Map)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${p['phrase']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${p['use'] ?? ''}'),
                trailing: SpeakButton('${p['phrase']}', Lang.en, size: 34),
              ),
        ],
      ],
    ]);
  }

  Widget _list(String title, List items, IconData icon, Color color) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          for (final s in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 8),
                Expanded(child: Text('$s')),
              ]),
            ),
        ]),
      );
}

// ---------------------------------------------------------------------------
// Daily plan

class DipPlanScreen extends ConsumerWidget {
  const DipPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final st = Stats(d);
    final ctrl = ref.read(appProvider.notifier);
    final plan = st.plan();
    final done = st.doneToday();
    final next = plan.where((e) => !done.contains(e.$1.key)).firstOrNull;
    final p = d.profile;
    return PremiumPage(
      title: 'Daily Learning Plan',
      subtitle: '${p.enMinutes + p.zhMinutes} minutes a day · ${p.enMinutes} English · ${p.zhMinutes} Chinese',
      children: [
        const Text('English focus', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        for (final e in planFocusLabels.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => ctrl.setDraft('plan.focus', e.key == 'ielts' ? null : e.key),
              child: Row(children: [
                Icon(st.focus == e.key ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: AppColors.blue),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.value, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      [for (final i in planItemsFor(e.key)) if (i.lang == Lang.en) i.label].join(' · '),
                      style: TextStyle(fontSize: 12.5, color: mutedText(context)),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        const SectionTitle('Time split'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (en, zh) in const [(30, 30), (40, 20), (20, 40), (45, 15), (60, 0)])
            ChoiceChip(
              label: Text('$en EN / $zh ZH'),
              selected: p.enMinutes == en && p.zhMinutes == zh,
              onSelected: (_) => ctrl.updateProfile((x) {
                x.enMinutes = en;
                x.zhMinutes = zh;
              }),
            ),
        ]),
        if (next != null) ...[
          const SectionTitle("Today's recommendation"),
          AppCard(
            onTap: () => context.push(next.$1.route),
            child: Row(children: [
              const Icon(Icons.star_rounded, color: AppColors.amber, size: 30),
              const SizedBox(width: 12),
              Expanded(child: Text('${next.$1.lang.label} · ${next.$1.label}: ${next.$1.subtitle} (${next.$2} min)')),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ],
        const SectionTitle("Today's plan"),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Column(children: [
            for (final (item, m) in plan)
              MenuRow(
                icon: done.contains(item.key) ? Icons.check_circle_rounded : skillIcon(item.skill),
                color: done.contains(item.key) ? AppColors.success : (item.lang == Lang.en ? AppColors.english : AppColors.chinese),
                title: '${item.lang == Lang.en ? 'EN' : 'ZH'} · ${item.label}',
                subtitle: item.subtitle,
                trailing: Text('$m min', style: TextStyle(color: mutedText(context))),
                onTap: () => context.push(item.route),
              ),
          ]),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Competency analytics

class DipProgressScreen extends ConsumerWidget {
  const DipProgressScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final log = d.en.log.where((e) => e.label.startsWith(dipLabel)).toList();
    int count(String area) => log.where((e) => e.label.startsWith('$dipLabel · $area')).length;
    int mins(String area) => log.where((e) => e.label.startsWith('$dipLabel · $area')).fold(0, (a, e) => a + e.minutes);
    final lab = log.where((e) => e.label.startsWith('$dipLabel · Research') && e.source == ScoreSource.objective && (e.max ?? 0) > 0).toList();
    final labPct = lab.isEmpty ? null : (100 * lab.fold<double>(0, (a, e) => a + e.score! / e.max!) / lab.length).round();
    final seen = {...?d.seen['dip.terms']};
    final saved = d.en.custom.where((w) => dipTerms.any((t) => t.term == w.word)).map((w) => w.word).toSet();
    final known = [for (final t in dipTerms) if ((d.en.srs[t.term]?.box ?? 0) >= 3) t.term];
    final areas = [
      ('Speaking', 'Simulator and AI teacher sessions', Icons.record_voice_over_rounded, AppColors.speaking),
      ('Vocabulary', 'Technical terms practised', Icons.style_rounded, AppColors.vocabulary),
      ('Research', 'Research Lab articles', Icons.travel_explore_rounded, AppColors.reading),
      ('Writing', 'Briefs, statements and letters', Icons.description_rounded, AppColors.writing),
    ];
    final weak = Stats(d).topWeak(Lang.en, 6);
    return PremiumPage(
      title: 'Competency Analytics',
      subtitle: 'Diplomatic English progress',
      children: [
        Row(children: [
          _stat(context, '${seen.length}/${dipTerms.length}', 'terms studied'),
          const SizedBox(width: 10),
          _stat(context, '${saved.length}', 'in flashcards'),
          const SizedBox(width: 10),
          _stat(context, labPct == null ? '—' : '$labPct%', 'lab quizzes'),
        ]),
        const SectionTitle('By competency'),
        AppCard(
          child: Column(children: [
            for (final (a, sub, icon, color) in areas)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(children: [
                  CircleAvatar(radius: 18, backgroundColor: color.withValues(alpha: 0.14), child: Icon(icon, color: color, size: 19)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(sub, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                    ]),
                  ),
                  Text('${count(a)} · ${mins(a)} min', style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
          ]),
        ),
        const SectionTitle('Vocabulary by field'),
        AppCard(
          child: Column(children: [
            for (final c in DipCat.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(width: 130, child: Text(c.label, style: const TextStyle(fontWeight: FontWeight.w600))),
                  Expanded(
                    child: LinearBar(
                      value: dipTerms.where((t) => t.cat == c && seen.contains(t.term)).length / dipTerms.where((t) => t.cat == c).length,
                      color: c.color,
                    ),
                  ),
                  SizedBox(
                    width: 52,
                    child: Text('${dipTerms.where((t) => t.cat == c && seen.contains(t.term)).length}/${dipTerms.where((t) => t.cat == c).length}',
                        textAlign: TextAlign.right, style: TextStyle(color: mutedText(context))),
                  ),
                ]),
              ),
            const SizedBox(height: 4),
            Text('${known.length} terms known well in flashcards (box 3 or higher).', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
          ]),
        ),
        const SectionTitle('Areas to improve'),
        AppCard(
          child: weak.isEmpty
              ? Text('After a simulator session, tap Feedback. Weak areas from AI feedback will appear here.', style: TextStyle(color: mutedText(context)))
              : Column(children: [
                  for (final w in weak)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(children: [Expanded(child: Text(w.key)), Text('${w.value}×', style: const TextStyle(fontWeight: FontWeight.w700))]),
                    ),
                ]),
        ),
        const SizedBox(height: 10),
        const Align(alignment: Alignment.centerLeft, child: SourceBadge(ScoreSource.objective)),
        const SizedBox(height: 4),
        Text('Lab quiz scores are objective. Speaking and writing feedback are AI estimates for practice, not official assessments.',
            style: TextStyle(fontSize: 12, color: mutedText(context))),
      ],
    );
  }

  Widget _stat(BuildContext context, String v, String l) => Expanded(
        child: AppCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(children: [
            Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text(l, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: mutedText(context))),
          ]),
        ),
      );
}

/// Simple multiple-choice quiz used by the Research Lab and term practice.
class QuizBlock extends StatefulWidget {
  const QuizBlock({super.key, required this.questions, required this.onFinished});
  final List<Map<String, dynamic>> questions;
  final void Function(int score, int max) onFinished;
  @override
  State<QuizBlock> createState() => _QuizBlockState();
}

class _QuizBlockState extends State<QuizBlock> {
  final Map<int, int> _a = {};
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final qs = widget.questions;
    final score = [for (var i = 0; i < qs.length; i++) if (_a[i] == qs[i]['answer']) i].length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (var i = 0; i < qs.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${i + 1}. ${qs[i]['q']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              for (var o = 0; o < (qs[i]['options'] as List).length; o++)
                InkWell(
                  onTap: _checked ? null : () => setState(() => _a[i] = o),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Icon(
                        _checked && o == qs[i]['answer']
                            ? Icons.check_circle_rounded
                            : (_a[i] == o ? (_checked ? Icons.cancel_rounded : Icons.radio_button_checked_rounded) : Icons.radio_button_off_rounded),
                        color: _checked && o == qs[i]['answer'] ? AppColors.success : (_checked && _a[i] == o ? AppColors.error : AppColors.blue),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${(qs[i]['options'] as List)[o]}')),
                    ]),
                  ),
                ),
              if (_checked && '${qs[i]['explanation'] ?? ''}'.isNotEmpty)
                Text('${qs[i]['explanation']}', style: TextStyle(fontSize: 13, color: mutedText(context))),
            ]),
          ),
        ),
      if (!_checked)
        FilledButton(
          onPressed: _a.length < qs.length
              ? null
              : () {
                  setState(() => _checked = true);
                  widget.onFinished(score, qs.length);
                },
          child: const Text('Check answers'),
        )
      else
        AppCard(
          child: Row(children: [
            Text('$score / ${qs.length}', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(width: 12),
            const SourceBadge(ScoreSource.objective),
          ]),
        ),
    ]);
  }
}

/// Keeps only well-formed multiple-choice questions from an AI reply.
List<Map<String, dynamic>> cleanQuestions(Object? list) => [
      if (list is List)
        for (final q in list)
          if (q is Map && q['q'] is String && q['options'] is List && (q['options'] as List).length >= 2 && q['answer'] is num &&
              (q['answer'] as num).toInt() >= 0 && (q['answer'] as num).toInt() < (q['options'] as List).length)
            {'q': q['q'], 'options': [for (final o in q['options'] as List) '$o'], 'answer': (q['answer'] as num).toInt(), 'explanation': '${q['explanation'] ?? ''}'},
    ];
