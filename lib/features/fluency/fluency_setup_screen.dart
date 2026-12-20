import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/fluency_content.dart';
import '../../shared/widgets/common.dart';

const _draftKey = 'fluency.config';

/// English Fluency: choose a topic, then level, practice mode, teacher style,
/// accent and session length.
class FluencySetupScreen extends ConsumerStatefulWidget {
  const FluencySetupScreen({super.key});
  @override
  ConsumerState<FluencySetupScreen> createState() => _FluencySetupScreenState();
}

class _FluencySetupScreenState extends ConsumerState<FluencySetupScreen> {
  FluencyConfig? _cfg;
  bool _choosingTopic = true;

  @override
  void initState() {
    super.initState();
    final d = ref.read(appProvider).data;
    FluencyConfig? saved;
    try {
      saved = FluencyConfig.fromJson(jsonDecode(d.drafts[_draftKey] ?? 'null'));
    } catch (_) {}
    _cfg = saved ?? FluencyConfig(topicId: 'general', accent: d.profile.accent);
  }

  void _pickTopic(FluencyTopic t) => setState(() {
        _cfg = _cfg!.copyWith(topicId: t.id, mode: t.id == 'general' ? FluencyMode.conversation : _cfg!.mode);
        _choosingTopic = false;
      });

  void _start() {
    final cfg = _cfg!;
    ref.read(appProvider.notifier).setDraft(_draftKey, jsonEncode(cfg.toJson()));
    context.push('/fluency/session', extra: cfg);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _choosingTopic,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _choosingTopic = true);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(_choosingTopic ? 'English Fluency' : _cfg!.topic.title)),
        body: _choosingTopic ? _topics() : _options(),
      ),
    );
  }

  Widget _topics() => ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        Text('Choose a topic', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: mutedText(context))),
        const SizedBox(height: 4),
        const Text('ជ្រើសរើសប្រធានបទ', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        for (final t in fluencyTopics)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => _pickTopic(t),
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: t.color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                  child: Icon(t.icon, color: t.color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(t.khmer, style: TextStyle(fontSize: 13, color: mutedText(context), height: 1.35)),
                  ]),
                ),
                if (_cfg?.topicId == t.id) const Icon(Icons.history_rounded, size: 18, color: AppColors.blue),
                const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          ),
      ]);

  Widget _options() {
    final cfg = _cfg!;
    final t = cfg.topic;
    Widget group(String title, String khmer, Widget child) => Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(khmer, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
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

    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
      AppCard(
        gradient: LinearGradient(colors: [t.color, Color.lerp(t.color, AppColors.navy, 0.5)!], begin: Alignment.topLeft, end: Alignment.bottomRight),
        child: Row(children: [
          Icon(t.icon, color: Colors.white, size: 36),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t.title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              Text(t.khmer, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 6),
              Text('Role-play partner: ${t.role}', style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ]),
          ),
          TextButton(
            onPressed: () => setState(() => _choosingTopic = true),
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            child: const Text('Change'),
          ),
        ]),
      ),
      group('1. Level', 'កម្រិត', chips<String>(const [('beginner', 'Beginner'), ('intermediate', 'Intermediate'), ('advanced', 'Advanced')], cfg.level, (v) => _cfg = cfg.copyWith(level: v))),
      group('2. Practice mode', 'របៀបហាត់',
          chips<FluencyMode>([for (final m in FluencyMode.values) (m, m.label)], cfg.mode, (v) => _cfg = cfg.copyWith(mode: v), icon: (m) => m.icon)),
      group('3. AI Teacher', 'គ្រូ AI',
          chips<String>(const [('friendly', 'Friendly'), ('professional', 'Professional'), ('ielts', 'Strict IELTS Coach')], cfg.teacher, (v) => _cfg = cfg.copyWith(teacher: v))),
      group('4. Accent', 'សំនៀង', chips<String>(const [('en-GB', '🇬🇧 British English'), ('en-US', '🇺🇸 American English')], cfg.accent, (v) => _cfg = cfg.copyWith(accent: v))),
      group('5. Practice time', 'រយៈពេលហាត់', chips<int>(const [(5, '5 min'), (10, '10 min'), (15, '15 min'), (30, '30 min')], cfg.minutes, (v) => _cfg = cfg.copyWith(minutes: v))),
      const SizedBox(height: 24),
      FilledButton.icon(onPressed: _start, icon: const Icon(Icons.play_arrow_rounded), label: Text('Start ${cfg.mode.label}')),
      const SizedBox(height: 8),
      Text(
        cfg.mode == FluencyMode.roleplay
            ? 'The AI plays: ${t.role}. It stays in character and still corrects your mistakes.'
            : 'Your AI teacher adapts to ${t.title.toLowerCase()} and your level.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12.5, color: mutedText(context)),
      ),
    ]);
  }
}
