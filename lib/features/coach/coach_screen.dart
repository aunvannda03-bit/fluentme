import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/ai_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../data/app_controller.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';

class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen({super.key});
  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  Lang _corrLang = Lang.en;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider).data;
    final ai = ref.watch(aiServiceProvider);
    final history = [
      for (final s in d.en.sessions) (Lang.en, s),
      for (final s in d.zh.sessions) (Lang.zh, s),
    ]..sort((a, b) => b.$2.updated.compareTo(a.$2.updated));
    final corrections = d.of(_corrLang).corrections;

    Widget teacher(Lang l) => Expanded(
          child: AppCard(
            gradient: LinearGradient(
              colors: l == Lang.en ? const [Color(0xFF1FA463), Color(0xFF0F6B3D)] : const [Color(0xFFE2481A), Color(0xFFA5280A)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onTap: () => context.push('/chat/${l.name}'),
            child: SizedBox(
              height: 120,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(l == Lang.en ? Icons.record_voice_over_rounded : Icons.translate_rounded, color: Colors.white, size: 30),
                const Spacer(),
                Text('${l.label} AI Teacher', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                Text(l == Lang.en ? 'British English · voice or text' : '普通话 · characters + pinyin', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              ]),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('AI Coach')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        if (!ai.available) ...[AiUnavailableCard(ai.unavailableReason ?? ''), const SizedBox(height: 12)],
        Row(children: [teacher(Lang.en), const SizedBox(width: 12), teacher(Lang.zh)]),
        const SectionTitle('Roleplay'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ActionChip(avatar: const Icon(Icons.work_rounded, size: 18), label: const Text('English Fluency topics'), onPressed: () => context.push('/fluency')),
          ActionChip(avatar: const Icon(Icons.storefront_rounded, size: 18), label: const Text('Chinese scenarios'), onPressed: () => context.push('/roleplay/zh')),
          ActionChip(avatar: const Icon(Icons.mic_rounded, size: 18), label: const Text('IELTS examiner'), onPressed: () => context.push('/ielts/speaking')),
        ]),
        SectionTitle('Conversation history', trailing: history.isEmpty ? null : 'Tap to continue'),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: history.isEmpty
              ? Padding(padding: const EdgeInsets.all(10), child: Text('Your conversations will appear here.', style: TextStyle(color: mutedText(context))))
              : Column(children: [
                  for (final (l, s) in history.take(12))
                    ListTile(
                      onTap: () => context.push('/chat/${l.name}?session=${s.id}'),
                      leading: CircleAvatar(
                        backgroundColor: l == Lang.en ? AppColors.english : AppColors.chinese,
                        child: Text(l == Lang.en ? 'EN' : '中', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                      ),
                      title: Text(s.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${s.messages.length} messages · ${shortDate(s.updated)}'),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                ]),
        ),
        const SectionTitle('Saved corrections'),
        SegmentedButton<Lang>(
          segments: const [ButtonSegment(value: Lang.en, label: Text('English')), ButtonSegment(value: Lang.zh, label: Text('Chinese'))],
          selected: {_corrLang},
          onSelectionChanged: (s) => setState(() => _corrLang = s.first),
        ),
        const SizedBox(height: 10),
        AppCard(
          child: corrections.isEmpty
              ? Text('Corrections from your conversations, speaking and writing are saved here.', style: TextStyle(color: mutedText(context)))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final c in corrections.take(30)) ...[
                    Text(c.original, style: const TextStyle(color: AppColors.error, decoration: TextDecoration.lineThrough)),
                    Text(c.corrected + (c.pinyin != null ? '  ${c.pinyin}' : ''), style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700)),
                    if (c.explanation.isNotEmpty || c.from != null)
                      Text([c.explanation, ?c.from].where((x) => x.isNotEmpty).join(' · '), style: TextStyle(color: mutedText(context), fontSize: 13)),
                    const Divider(height: 20),
                  ],
                ]),
        ),
      ]),
    );
  }
}
