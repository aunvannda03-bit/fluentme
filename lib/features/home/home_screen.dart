import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/content/english_content.dart';
import '../../data/models.dart';
import '../../data/stats.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';
import '../onboarding/choose_academy_screen.dart';

IconData skillIcon(String skill) => switch (skill) {
      'speaking' => Icons.mic_rounded,
      'listening' => Icons.headphones_rounded,
      'reading' => Icons.menu_book_rounded,
      'writing' => Icons.edit_rounded,
      'vocabulary' => Icons.style_rounded,
      'pinyin' => Icons.graphic_eq_rounded,
      'grammar' => Icons.rule_rounded,
      'characters' => Icons.brush_rounded,
      _ => Icons.school_rounded,
    };

Color skillColor(String skill) => switch (skill) {
      'speaking' => AppColors.speaking,
      'listening' => AppColors.listening,
      'reading' => AppColors.reading,
      'writing' => AppColors.writing,
      'vocabulary' => AppColors.vocabulary,
      'pinyin' => AppColors.chinese,
      _ => AppColors.blue,
    };

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider).data;
    final st = Stats(d);
    final p = d.profile;
    final now = DateTime.now();
    final plan = st.plan();
    final done = st.doneToday();
    final mins = st.minutesToday();
    final next = plan.where((e) => !done.contains(e.$1.key)).firstOrNull;
    final dayIndex = now.difference(DateTime(2024)).inDays;
    final ew = englishWords[dayIndex % englishWords.length];
    final zw = chineseWords[dayIndex % chineseWords.length];
    int planned(String key) => plan.where((e) => e.$1.key == key).map((e) => e.$2).firstOrNull ?? 0;
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];

    return Scaffold(
      drawer: const _HomeDrawer(),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Row(children: [
            Builder(builder: (c) => IconButton(tooltip: 'Menu', onPressed: () => Scaffold.of(c).openDrawer(), icon: const Icon(Icons.menu_rounded))),
            const Expanded(child: Center(child: Wordmark(size: 26))),
            IconButton(
              tooltip: "Today's plan",
              onPressed: () => _showPlan(context, plan, done),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${greeting(now)},\n${p.name.isEmpty ? 'Learner' : p.name}!',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15)),
                const SizedBox(height: 4),
                Text("Ready for today's practice? · ${longDate(now)}", style: TextStyle(color: mutedText(context))),
              ]),
            ),
            CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.blue.withValues(alpha: 0.15),
              child: Text(
                p.name.isEmpty ? '🙂' : p.name.characters.first.toUpperCase(),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.blue),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          AppCard(
            gradient: const LinearGradient(colors: [AppColors.navyLight, AppColors.navy], begin: Alignment.topLeft, end: Alignment.bottomRight),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.local_fire_department_rounded, color: AppColors.amber, size: 40),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Daily Learning Goal', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
                    Text('${p.dailyGoal} minutes', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                  ]),
                ),
                Column(children: [
                  Text('${st.streak()}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  const Text('day streak', style: TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ]),
              const SizedBox(height: 14),
              LinearBar(value: mins / (p.dailyGoal == 0 ? 1 : p.dailyGoal), color: AppColors.english, height: 10, background: Colors.white24),
              const SizedBox(height: 8),
              Center(
                child: Text('$mins / ${p.dailyGoal} min completed · ${done.length} of ${plan.length} plan items',
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            for (final (skill, label, route, key) in const [
              ('speaking', 'Speaking', '/ielts/speaking', 'en-speaking'),
              ('listening', 'Listening', '/practice/en-listening', 'en-listening'),
              ('writing', 'Writing', '/ielts/writing', 'en-writing'),
              ('vocabulary', 'Vocabulary', '/flashcards/zh', 'zh-vocab'),
            ])
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: SkillTile(
                    icon: skillIcon(skill),
                    label: label,
                    sub: '${planned(key)} min',
                    color: skillColor(skill),
                    onTap: () => context.push(route),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 14),
          if (next != null)
            AppCard(
              onTap: () => context.push(next.$1.route),
              child: Row(children: [
                const Icon(Icons.lightbulb_rounded, color: AppColors.amber, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("Today's Recommendation", style: TextStyle(fontWeight: FontWeight.w800)),
                    Text('${next.$1.lang.label} ${next.$1.label.toLowerCase()}: ${next.$1.subtitle} · ${next.$2} min',
                        style: TextStyle(color: mutedText(context), fontSize: 13.5)),
                  ]),
                ),
                const Icon(Icons.chevron_right),
              ]),
            )
          else
            AppCard(
              color: AppColors.english.withValues(alpha: 0.12),
              child: const Row(children: [
                Icon(Icons.emoji_events_rounded, color: AppColors.english),
                SizedBox(width: 10),
                Expanded(child: Text("Today's plan is complete. Extra practice still counts towards your minutes.")),
              ]),
            ),
          const SectionTitle('Your academies'),
          Row(children: [
            Expanded(
              child: AcademyCard(
                english: true,
                compact: true,
                height: 170,
                onTap: () => context.push('/english'),
                footer: _AcademyProgress(st.minutesToday(Lang.en), p.enMinutes, AppColors.english),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AcademyCard(
                english: false,
                compact: true,
                height: 170,
                onTap: () => context.push('/chinese'),
                footer: _AcademyProgress(st.minutesToday(Lang.zh), p.zhMinutes, AppColors.chinese),
              ),
            ),
          ]),
          SectionTitle("Today's plan", trailing: '${p.enMinutes} English · ${p.zhMinutes} Chinese'),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(children: [for (final (item, m) in plan) _PlanRow(item, m, done.contains(item.key))]),
          ),
          const SectionTitle("Today's vocabulary"),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: _WordOfDay(word: ew.word, sub: ew.meaning, lang: Lang.en)),
            const SizedBox(width: 12),
            Expanded(child: _WordOfDay(word: zw.word, sub: '${zw.pinyin} · ${zw.meaning}', lang: Lang.zh)),
          ]),
          SectionTitle('Weekly summary', trailing: '${st.lastDays(7).fold(0, (a, b) => a + b)} min this week'),
          AppCard(
            child: WeekBars(values: st.lastDays(7), labels: [for (final d in days) weekdayShort(d).substring(0, 2)], goal: p.dailyGoal),
          ),
        ]),
      ),
    );
  }

  void _showPlan(BuildContext context, List<(PlanItem, int)> plan, Set<String> done) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), children: [
          const Text('Upcoming activities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Reminders are not available in this version, so check back here each day.', style: TextStyle(color: mutedText(context))),
          const SizedBox(height: 8),
          for (final (item, m) in plan.where((e) => !done.contains(e.$1.key)))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(skillIcon(item.skill), color: skillColor(item.skill)),
              title: Text('${item.lang.label} · ${item.label}'),
              trailing: Text('$m min'),
              onTap: () {
                Navigator.pop(c);
                context.push(item.route);
              },
            ),
          if (plan.every((e) => done.contains(e.$1.key))) const Text('Everything is done for today.'),
        ]),
      ),
    );
  }
}

class _AcademyProgress extends StatelessWidget {
  const _AcademyProgress(this.done, this.goal, this.color);
  final int done, goal;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LinearBar(value: done / (goal == 0 ? 1 : goal), color: color, background: Colors.white70),
        const SizedBox(height: 4),
        Text('$done of $goal min today', style: const TextStyle(fontSize: 12, color: AppColors.navy, fontWeight: FontWeight.w600)),
      ]);
}

class _PlanRow extends StatelessWidget {
  const _PlanRow(this.item, this.minutes, this.done);
  final PlanItem item;
  final int minutes;
  final bool done;
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: () => context.push(item.route),
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: done ? AppColors.success.withValues(alpha: 0.15) : (item.lang == Lang.en ? AppColors.english : AppColors.chinese),
          child: done
              ? const Icon(Icons.check_rounded, color: AppColors.success)
              : Text(item.lang == Lang.en ? 'EN' : '中', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
        ),
        title: Text(item.label,
            style: TextStyle(fontWeight: FontWeight.w700, decoration: done ? TextDecoration.lineThrough : null, color: done ? mutedText(context) : null)),
        subtitle: Text(item.subtitle, style: TextStyle(fontSize: 12.5, color: mutedText(context))),
        trailing: Text('$minutes min', style: TextStyle(color: mutedText(context))),
      );
}

class _WordOfDay extends StatelessWidget {
  const _WordOfDay({required this.word, required this.sub, required this.lang});
  final String word, sub;
  final Lang lang;
  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(lang.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: lang == Lang.en ? AppColors.english : AppColors.chinese)),
          Row(children: [
            Expanded(child: Text(word, style: TextStyle(fontSize: lang == Lang.zh ? 30 : 21, fontWeight: FontWeight.w700))),
            SpeakButton(word, lang, size: 36),
          ]),
          Text(sub, style: TextStyle(color: mutedText(context), fontSize: 13)),
        ]),
      );
}

class _HomeDrawer extends StatelessWidget {
  const _HomeDrawer();
  @override
  Widget build(BuildContext context) {
    void open(String r) {
      Navigator.pop(context);
      context.push(r);
    }

    return NavigationDrawer(
      children: [
        const Padding(padding: EdgeInsets.fromLTRB(24, 24, 24, 16), child: Row(children: [LogoMark(size: 40), SizedBox(width: 10), Wordmark(size: 22)])),
        ListTile(leading: const Icon(Icons.workspace_premium_rounded), title: const Text('IELTS Academic Centre'), onTap: () => open('/ielts')),
        ListTile(leading: const Icon(Icons.assignment_rounded), title: const Text('IELTS mock test'), onTap: () => open('/ielts/mock')),
        ListTile(leading: const Icon(Icons.translate_rounded), title: const Text('HSK 3.0 Centre'), onTap: () => open('/hsk')),
        ListTile(leading: const Icon(Icons.graphic_eq_rounded), title: const Text('Pinyin trainer'), onTap: () => open('/chinese/pinyin')),
        ListTile(leading: const Icon(Icons.brush_rounded), title: const Text('Chinese characters'), onTap: () => open('/chinese/characters')),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.settings_rounded),
          title: const Text('Settings'),
          onTap: () {
            Navigator.pop(context);
            context.go('/profile');
          },
        ),
      ],
    );
  }
}
