import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/services/voice_services.dart';
import '../../core/theme/app_colors.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';

class PinyinBasicsScreen extends ConsumerWidget {
  const PinyinBasicsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Future<void> say(String t) async {
      final ok = await ref.read(ttsProvider).speak(t, Lang.zh, rate: ref.read(appProvider).data.profile.speechRate);
      if (!ok && context.mounted) showVoiceHelp(context, Lang.zh);
    }
    Widget grid(List<(String, String, String)> items) => Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (sound, hz, py) in items)
            SizedBox(
              width: 92,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () => say(hz),
                child: Column(children: [
                  Text(sound, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  Text('$hz $py', style: TextStyle(fontSize: 12.5, color: mutedText(context))),
                ]),
              ),
            ),
        ]);

    return Scaffold(
      appBar: AppBar(title: const Text('Mandarin Basics')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('What is Mandarin?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              'Mandarin is written in characters (汉字 hànzì). FluentMe uses Simplified characters, as in mainland China. '
              'Pinyin spells the sounds with the Latin alphabet, and tone marks show the pitch of each syllable.',
              style: TextStyle(color: mutedText(context)),
            ),
          ]),
        ),
        const SectionTitle('Four tones and the neutral tone', trailing: 'Tap to hear'),
        AppCard(
          child: Column(children: [
            for (var t = 0; t < 4; t++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => say(toneSets[0][t].$1),
                leading: Text(toneSets[0][t].$1, style: const TextStyle(fontSize: 28)),
                title: Text(toneSets[0][t].$2, style: const TextStyle(fontSize: 18, color: AppColors.chinese, fontWeight: FontWeight.w700)),
                subtitle: Text(['1st tone · high and level', '2nd tone · rising', '3rd tone · low, dipping', '4th tone · sharp fall'][t]),
                trailing: const Icon(Icons.volume_up_rounded),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => say('妈妈'),
              leading: const Text('吗', style: TextStyle(fontSize: 28)),
              title: const Text('ma', style: TextStyle(fontSize: 18, color: AppColors.chinese, fontWeight: FontWeight.w700)),
              subtitle: const Text('Neutral tone · short and light, no mark (妈妈 māma)'),
              trailing: const Icon(Icons.volume_up_rounded),
            ),
          ]),
        ),
        const SectionTitle('Initials'),
        grid(pinyinInitials),
        const SectionTitle('Finals'),
        grid(pinyinFinals),
        const SectionTitle('Rules worth knowing'),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (title, body) in const [
              ('Where the tone mark goes', 'On a or e if present; in ou, on the o; otherwise on the last vowel (liù, guì).'),
              ('Two third tones', 'The first becomes a rising tone: 你好 is written nǐ hǎo but said ní hǎo.'),
              ('不 bù', 'Becomes bú before a fourth tone: 不是 bú shì.'),
              ('一 yī', 'Becomes yí before a fourth tone (一个 yí gè) and yì before other tones (一天 yì tiān).'),
              ('ü after j, q, x and y', 'It is written u: 学 xué, 去 qù.'),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(body, style: TextStyle(color: mutedText(context))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: () => context.push('/chinese/pinyin'), child: const Text('Practise in the Pinyin Trainer')),
      ]),
    );
  }
}
