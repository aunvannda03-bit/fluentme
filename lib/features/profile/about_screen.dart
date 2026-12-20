import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/config/app_info.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: isDark(context) ? null : Colors.white,
        appBar: AppBar(backgroundColor: isDark(context) ? null : Colors.white, surfaceTintColor: Colors.transparent, title: const Text('About Us')),
        body: ListView(padding: EdgeInsets.zero, children: [
          Column(children: [
            const SizedBox(height: 8),
            const LogoMark(size: 84),
            const SizedBox(height: 10),
            const Wordmark(size: 34),
            const SizedBox(height: 6),
            Text('Learn languages. Build fluency. Achieve your goals.', style: TextStyle(color: mutedText(context))),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: AppColors.blue.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(20)),
              child: const Text('Version $appVersionLabel', style: TextStyle(color: AppColors.blue, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 6),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(
                'FluentMe helps learners build real fluency in two languages every day: British English with IELTS Academic preparation, '
                'and Mandarin Chinese from the very first lesson to the HSK 3.0 pathway. Short daily plans, friendly AI teachers and honest feedback '
                'make steady progress possible in just a few minutes a day.',
                style: TextStyle(color: mutedText(context), height: 1.5),
              ),
              const SizedBox(height: 18),
              AppCard(
                child: Row(children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [AppColors.navyLight, AppColors.navy]),
                    ),
                    alignment: Alignment.center,
                    child: const Text('AV', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Developed by', style: TextStyle(fontSize: 12, color: mutedText(context))),
                      const Text(developerName, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      const Text(developerNameKhmer, style: TextStyle(fontSize: 16, color: AppColors.navyLight)),
                      const SizedBox(height: 2),
                      const Text(developerRole, style: TextStyle(color: AppColors.amber, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: ListTile(
                  leading: const Icon(Icons.mail_rounded, color: AppColors.blue),
                  title: const Text('Contact'),
                  subtitle: const Text(developerEmail),
                  trailing: IconButton(
                    tooltip: 'Copy email',
                    icon: const Icon(Icons.copy_rounded),
                    onPressed: () {
                      Clipboard.setData(const ClipboardData(text: developerEmail));
                      showMessage(context, 'Email copied.');
                    },
                  ),
                  onTap: () async {
                    final ok = await launchUrl(Uri(scheme: 'mailto', path: developerEmail, query: 'subject=${Uri.encodeComponent('FluentMe')}'));
                    if (!ok && context.mounted) showMessage(context, 'No email app found. The address is $developerEmail.');
                  },
                ),
              ),
              const SizedBox(height: 18),
              const Text('What FluentMe offers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              for (final (icon, color, title, body) in const [
                (Icons.workspace_premium_rounded, AppColors.english, 'English Academy', 'British English fluency, 13 conversation topics and IELTS Academic practice for all four skills.'),
                (Icons.translate_rounded, AppColors.chinese, 'Chinese Academy', 'Pinyin, tones, characters with stroke order, vocabulary and the HSK 3.0 pathway.'),
                (Icons.smart_toy_rounded, AppColors.writing, 'AI teachers', 'Conversation, role-play and feedback that adapts to your weaknesses.'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(icon, color: color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(body, style: TextStyle(color: mutedText(context), fontSize: 13.5)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                'AI scores are estimates, not official IELTS or HSK results. FluentMe is not affiliated with IELTS, the British Council, IDP, '
                'Cambridge University Press & Assessment, or the Center for Language Education and Cooperation.\n\n'
                'Credits: Chinese stroke data from Make Me a Hanzi (Arphic Public License). Built with Flutter and Supabase.',
                style: TextStyle(fontSize: 12, color: mutedText(context), height: 1.5),
              ),
              const SizedBox(height: 16),
              Center(child: Text('© 2026 $developerName', style: TextStyle(fontSize: 12.5, color: mutedText(context)))),
            ]),
          ),
        ]),
      );
}
