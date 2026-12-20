import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/fluency_content.dart';
import '../../shared/widgets/common.dart';
import '../../shared/widgets/premium.dart';

const _draftKey = 'fluency.config';

/// English Fluency: choose a topic from the grid, then level, practice mode,
/// teacher style, accent and session length.
class FluencySetupScreen extends ConsumerStatefulWidget {
  const FluencySetupScreen({super.key, this.initialTopic});
  final String? initialTopic;
  @override
  ConsumerState<FluencySetupScreen> createState() => _FluencySetupScreenState();
}

class _FluencySetupScreenState extends ConsumerState<FluencySetupScreen> {
  late FluencyConfig _cfg;
  bool _choosingTopic = true;
  String _filter = 'all';
  bool _voice = false;

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider).data;
    FluencyConfig? saved;
    try {
      saved = FluencyConfig.fromJson(jsonDecode(d.drafts[_draftKey] ?? 'null'));
    } catch (_) {}
    _cfg = (saved ?? FluencyConfig(topicId: 'general', accent: d.profile.accent)).copyWith(topicId: widget.initialTopic);
    _voice = d.drafts['fluency.voice'] == '1';
    if (widget.initialTopic != null) _choosingTopic = false;
  }

  void _next() {
    final t = _cfg.topic;
    if (t.route != null) {
      context.push(t.route!);
      return;
    }
    setState(() {
      if (t.id == 'general' && _cfg.mode == FluencyMode.roleplay) _cfg = _cfg.copyWith(mode: FluencyMode.conversation);
      _choosingTopic = false;
    });
  }

  void _start() {
    final ctrl = ref.read(appProvider.notifier);
    ctrl.setDraft(_draftKey, jsonEncode(_cfg.copyWith().toJson()..remove('scenario')));
    ctrl.setDraft('fluency.voice', _voice ? '1' : null);
    final talk = _cfg.mode == FluencyMode.conversation || _cfg.mode == FluencyMode.roleplay;
    context.push(talk && _voice ? '/voice' : '/fluency/session', extra: _cfg);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _choosingTopic || widget.initialTopic != null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) setState(() => _choosingTopic = true);
        },
        child: _choosingTopic ? _topics() : _options(),
      );

  Widget _topics() {
    final items = [for (final t in fluencyTopics) if (_filter == 'all' || t.category == _filter) t];
    final selected = _cfg.topic;
    return PremiumPage(
      title: 'English Fluency',
      subtitle: 'Select a topic to practise English',
      bottom: GradientButton(label: selected.route != null ? 'Open ${selected.title}' : 'Start Learning', onPressed: _next),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final (id, label) in fluencyFilters)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _filter == id,
                  showCheckmark: false,
                  selectedColor: const Color(0xFF2F7BFF),
                  labelStyle: TextStyle(color: _filter == id ? Colors.white : null, fontWeight: FontWeight.w700),
                  shape: const StadiumBorder(),
                  onSelected: (_) => setState(() => _filter = id),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.98,
          children: [
            for (final t in items)
              PictureTile(
                icon: t.icon,
                color: t.color,
                label: t.short ?? t.title,
                selected: t.id == selected.id,
                onTap: () => setState(() => _cfg = _cfg.copyWith(topicId: t.id)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(selected.blurb, textAlign: TextAlign.center, style: TextStyle(color: mutedText(context), fontSize: 13)),
      ],
    );
  }

  Widget _options() {
    final cfg = _cfg;
    final t = cfg.topic;
    Widget group(String title, Widget child) => Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            child,
          ]),
        );
    Widget chips<T>(List<(T, String)> items, T selected, void Function(T) onSelect, {IconData Function(T)? icon}) => Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (v, label) in items)
            ChoiceChip(
              avatar: icon == null ? null : Icon(icon(v), size: 18),
              label: Text(label),
              selected: v == selected,
              showCheckmark: icon == null,
              onSelected: (_) => setState(() => onSelect(v)),
            ),
        ]);
    final talk = cfg.mode == FluencyMode.conversation || cfg.mode == FluencyMode.roleplay;

    return PremiumPage(
      title: t.title,
      subtitle: t.blurb,
      back: true,
      bottom: GradientButton(label: 'Start ${cfg.mode.label}', icon: Icons.play_arrow_rounded, onPressed: _start),
      header: t.role.isEmpty
          ? null
          : Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                child: Text('Role-play partner: ${t.role}', style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ),
      children: [
        group('Level', chips<String>(const [('beginner', 'Beginner'), ('intermediate', 'Intermediate'), ('advanced', 'Advanced')], cfg.level, (v) => _cfg = cfg.copyWith(level: v))),
        group('Practice mode',
            chips<FluencyMode>([for (final m in FluencyMode.values) (m, m.label)], cfg.mode, (v) => _cfg = cfg.copyWith(mode: v), icon: (m) => m.icon)),
        group('AI teacher',
            chips<String>(const [('friendly', 'Friendly'), ('professional', 'Professional'), ('ielts', 'Strict IELTS Coach')], cfg.teacher, (v) => _cfg = cfg.copyWith(teacher: v))),
        group('Accent', chips<String>(const [('en-GB', '🇬🇧 British English'), ('en-US', '🇺🇸 American English')], cfg.accent, (v) => _cfg = cfg.copyWith(accent: v))),
        group('Practice time', chips<int>(const [(5, '5 min'), (10, '10 min'), (15, '15 min'), (30, '30 min')], cfg.minutes, (v) => _cfg = cfg.copyWith(minutes: v))),
        if (talk)
          group(
            'How to talk',
            chips<bool>(const [(false, 'Chat (type or speak)'), (true, 'Voice coach (hands-free)')], _voice, (v) => _voice = v,
                icon: (v) => v ? Icons.graphic_eq_rounded : Icons.chat_bubble_rounded),
          ),
        const SizedBox(height: 16),
        Text(
          cfg.mode == FluencyMode.roleplay
              ? 'The AI plays: ${t.role}. It stays in character and still corrects your mistakes.'
              : 'Your AI teacher adapts to ${t.title} and your level.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: mutedText(context)),
        ),
        const SizedBox(height: 4),
        TextButton(onPressed: () => setState(() => _choosingTopic = true), child: const Text('Change topic', style: TextStyle(color: AppColors.blue))),
      ],
    );
  }
}
