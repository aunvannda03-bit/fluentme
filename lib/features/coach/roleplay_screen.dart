import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../data/content/chinese_content.dart';
import '../../data/content/english_content.dart';
import '../../data/models.dart';
import '../../shared/widgets/common.dart';

class RoleplayScreen extends StatelessWidget {
  const RoleplayScreen({super.key, required this.lang});
  final Lang lang;
  @override
  Widget build(BuildContext context) {
    final list = lang == Lang.en ? englishScenarios : chineseScenarios;
    final color = lang == Lang.en ? AppColors.english : AppColors.chinese;
    return Scaffold(
      appBar: AppBar(title: Text('${lang.label} roleplay')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) => AppCard(
          onTap: () => context.pushReplacement('/chat/${lang.name}?scenario=$i'),
          child: Row(children: [
            CircleAvatar(backgroundColor: color, child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(list[i].title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(list[i].description, style: TextStyle(color: mutedText(context), fontSize: 13.5)),
              ]),
            ),
            const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}
