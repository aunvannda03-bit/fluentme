import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/dates.dart';
import '../../core/services/notifications.dart';
import '../../data/app_controller.dart';
import '../../data/content/chinese_content.dart';
import '../../data/models.dart';
import '../../data/word_hour.dart';
import '../../data/stats.dart';
import '../../shared/widgets/art.dart';
import '../../shared/widgets/common.dart';
import '../../core/services/account.dart';
import '../../shared/widgets/friend_art.dart';
import '../../shared/widgets/premium.dart';
import '../friend/friend_screen.dart';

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
    final hourIndex = now.difference(DateTime(2024)).inHours;
    final zw = chineseWords[hourIndex % chineseWords.length];
    ref.read(notifierProvider).reschedule(d);
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];

    final user = ref.watch(authUserProvider).value;
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;
    final enPct = st.minutesToday(Lang.en) / (p.enMinutes == 0 ? 1 : p.enMinutes);
    final zhPct = st.minutesToday(Lang.zh) / (p.zhMinutes == 0 ? 1 : p.zhMinutes);
    final weekPct = st.lastDays(7).fold(0, (a, b) => a + b) / ((p.dailyGoal == 0 ? 1 : p.dailyGoal) * 7);
    final dark = isDark(context);

    return Scaffold(
      drawer: const _HomeDrawer(),
      backgroundColor: dark ? null : Premium.sheet,
      body: ListView(padding: EdgeInsets.zero, children: [
        PremiumBackdrop(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 44),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  Builder(builder: (c) => IconButton(tooltip: 'Menu', onPressed: () => Scaffold.of(c).openDrawer(), icon: const Icon(Icons.menu_rounded, color: Colors.white))),
                  const Expanded(child: Center(child: Row(mainAxisSize: MainAxisSize.min, children: [AppIcon(size: 30, shadow: false), SizedBox(width: 8), Wordmark(size: 24, light: true)]))),
                  IconButton(
                    tooltip: "Today's plan",
                    onPressed: () => _showPlan(context, plan, done),
                    icon: Badge(isLabelVisible: next != null, backgroundColor: AppColors.chinese, smallSize: 8, child: const Icon(Icons.notifications_none_rounded, color: Colors.white)),
                  ),
                ]),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                      child: CircleAvatar(
                        radius: 30,
                        backgroundColor: const Color(0xFFDCE8FF),
                        foregroundImage: avatarUrl != null && avatarUrl.startsWith('https://') ? NetworkImage(avatarUrl) : null,
                        child: Text(p.name.isEmpty ? '🙂' : p.name.characters.first.toUpperCase(),
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.navy)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${greeting(now)}${p.name.isEmpty ? '' : ', ${p.name.split(' ').first}'}!',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text("Let's achieve your goals today.", style: TextStyle(color: Colors.white.withValues(alpha: 0.85))),
                      ]),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A2463).withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  child: Column(children: [
                    Row(children: [
                      const Icon(Icons.local_fire_department_rounded, color: AppColors.amber, size: 40),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          const Text('Daily Learning Goal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          Text('${p.dailyGoal} minutes', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('$mins min', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                        const Text('completed', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ]),
                    ]),
                    const SizedBox(height: 12),
                    LinearBar(value: mins / (p.dailyGoal == 0 ? 1 : p.dailyGoal), color: const Color(0xFF34C46E), height: 10, background: Colors.white24),
                    const SizedBox(height: 8),
                    Text(
                      mins >= p.dailyGoal ? 'Goal reached. Brilliant work!' : (mins == 0 ? "Let's start with your first activity." : 'Keep going!'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -26),
          child: Container(
            decoration: BoxDecoration(
              color: dark ? AppColors.bgDark : Premium.sheet,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(child: _AcademyTile(english: true, sub: 'IELTS ${p.ieltsTarget.toStringAsFixed(1)} Target', onTap: () => context.push('/english'))),
                const SizedBox(width: 12),
                Expanded(child: _AcademyTile(english: false, sub: 'HSK 3.0 · Level ${d.hsk.target}', onTap: () => context.push('/chinese'))),
              ]),
              const SizedBox(height: 12),
              _TalkWithAiCard(friend: personaOf(d)?.name),
              const SizedBox(height: 14),
              if (next != null)
                AppCard(
                  padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                  child: Row(children: [
                    const Icon(Icons.star_rounded, color: AppColors.amber, size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text("Today's Recommendation", style: TextStyle(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('${next.$1.lang.label} · ${next.$1.label}: ${next.$1.subtitle} (${next.$2} min)',
                            maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: mutedText(context), fontSize: 13)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(64, 40), padding: const EdgeInsets.symmetric(horizontal: 18)),
                      onPressed: () => context.push(next.$1.route),
                      child: const Text('Start'),
                    ),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
                child: Row(children: [
                  const Expanded(child: Text('Your Progress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                  TextButton(onPressed: () => context.go('/progress'), child: const Text('View all ›')),
                ]),
              ),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                child: Row(children: [
                  Expanded(child: _Ring(enPct, 'English today', const Color(0xFF2F7BFF))),
                  Expanded(child: _Ring(zhPct, 'Chinese today', AppColors.amber)),
                  Expanded(child: _Ring(weekPct, 'This week', const Color(0xFFC03AD8))),
                ]),
              ),
              const SizedBox(height: 14),
              AppCard(
                gradient: Premium.gradient,
                onTap: () => context.push('/diplomacy'),
                child: Row(children: [
                  const Icon(Icons.account_balance_rounded, color: Colors.white, size: 34),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Diplomatic English', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                      Text('UN terminology, geopolitics, trade, negotiation and policy writing',
                          style: TextStyle(color: Colors.white70, fontSize: 12.5)),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: Colors.white.withValues(alpha: 0.9)),
                ]),
              ),
              SectionTitle("Today's plan", trailing: '${p.enMinutes} English · ${p.zhMinutes} Chinese'),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Column(children: [for (final (item, m) in plan) _PlanRow(item, m, done.contains(item.key))]),
              ),
              const SectionTitle('Word of the hour'),
              const _WordOfHour(),
              const SizedBox(height: 12),
              _WordOfDay(word: zw.word, sub: '${zw.pinyin} · ${zw.meaning}', lang: Lang.zh),
              SectionTitle('Weekly summary', trailing: '${st.lastDays(7).fold(0, (a, b) => a + b)} min this week'),
              AppCard(
                child: WeekBars(values: st.lastDays(7), labels: [for (final d in days) weekdayShort(d).substring(0, 2)], goal: p.dailyGoal),
              ),
            ]),
          ),
        ),
      ]),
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
          Text('Turn on a daily study reminder in Profile → Notifications.', style: TextStyle(color: mutedText(context))),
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

class _AcademyTile extends StatelessWidget {
  const _AcademyTile({required this.english, required this.sub, required this.onTap});
  final bool english;
  final String sub;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final bg = english
        ? (dark ? const [Color(0xFF16305F), Color(0xFF142039)] : const [Color(0xFFE3EEFF), Color(0xFFF7FAFF)])
        : (dark ? const [Color(0xFF4A2A1C), Color(0xFF142039)] : const [Color(0xFFFFE7CC), Color(0xFFFFF7EE)]);
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 168,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: bg, begin: Alignment.topCenter, end: Alignment.bottomCenter),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: const Color(0xFF0E2A5E).withValues(alpha: 0.07), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              FlagBadge(english ? FlagKind.uk : FlagKind.china, size: 46),
              const SizedBox(height: 8),
              Text(english ? 'English\nAcademy' : 'Chinese\nAcademy',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.1)),
              const SizedBox(height: 4),
              Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: mutedText(context))),
              const Spacer(),
              Align(
                alignment: Alignment.bottomRight,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(shape: BoxShape.circle, gradient: Premium.button),
                  child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 17),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _TalkWithAiCard extends StatelessWidget {
  const _TalkWithAiCard({this.friend});
  final String? friend;
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF6A3DF0), Color(0xFF1450E0)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: const Color(0xFF4B3DF0).withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => context.push('/friend'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
              child: Row(children: [
                const RobotArt(size: 84),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Talk with AI', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      friend == null ? 'Your AI friend: Vannda or Rose. Just talk, hands-free.' : 'Continue talking with $friend. Hands-free voice chat.',
                      style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3),
                    ),
                  ]),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: const Icon(Icons.call_rounded, color: Color(0xFF1F9D57)),
                ),
              ]),
            ),
          ),
        ),
      );
}

class _Ring extends StatelessWidget {
  const _Ring(this.value, this.label, this.color);
  final double value;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(children: [
        ProgressRing(
          value: value,
          size: 70,
          stroke: 8,
          color: color,
          child: Text('${(value.clamp(0, 1) * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ),
        const SizedBox(height: 6),
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: mutedText(context), fontWeight: FontWeight.w600)),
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

/// A new English word every hour, with its full meaning; refreshes on the hour.
class _WordOfHour extends ConsumerStatefulWidget {
  const _WordOfHour();
  @override
  ConsumerState<_WordOfHour> createState() => _WordOfHourState();
}

class _WordOfHourState extends ConsumerState<_WordOfHour> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  void _arm() {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day, now.hour + 1);
    _t = Timer(next.difference(now) + const Duration(seconds: 1), () {
      if (!mounted) return;
      setState(() {});
      _arm();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final w = wordForHour(now);
    final s = NotifySettings.of(ref.watch(appProvider).data);
    final mins = 60 - now.minute;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text('${w.tag} · next word in $mins min',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.english)),
          ),
          TextButton(onPressed: () => _today(context, s.from), child: const Text("Today's words")),
        ]),
        Row(children: [
          Expanded(
            child: Text.rich(TextSpan(children: [
              TextSpan(text: w.word, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              if (w.pos.isNotEmpty) TextSpan(text: '  ${w.pos}', style: TextStyle(fontSize: 13, color: mutedText(context), fontStyle: FontStyle.italic)),
            ])),
          ),
          SpeakButton(w.word, Lang.en, size: 38),
        ]),
        const SizedBox(height: 4),
        Text(w.meaning, style: const TextStyle(fontSize: 15, height: 1.4)),
        if (w.example.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('“${w.example}”', style: TextStyle(fontSize: 14, height: 1.4, color: mutedText(context), fontStyle: FontStyle.italic)),
        ],
        if (w.km.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(w.km, style: const TextStyle(fontSize: 14, color: AppColors.chinese)),
        ],
        if (!s.hourly) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.notifications_active_rounded, size: 18),
            label: const Text('Get each new word as a notification'),
          ),
        ],
      ]),
    );
  }

  void _today(BuildContext context, int from) {
    final list = wordsToday(DateTime.now(), fromHour: from);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.8,
        builder: (c, scroll) => ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          Text("Today's words (${list.length})", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          for (final (t, w) in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Text('${t.hour.toString().padLeft(2, '0')}:00', style: TextStyle(color: mutedText(c), fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(w.word, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                    SpeakButton(w.word, Lang.en, size: 34),
                  ]),
                  Text(w.meaning, style: const TextStyle(height: 1.4)),
                  if (w.example.isNotEmpty) Text('“${w.example}”', style: TextStyle(color: mutedText(c), fontStyle: FontStyle.italic, height: 1.4)),
                  if (w.km.isNotEmpty) Text(w.km, style: const TextStyle(color: AppColors.chinese)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }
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
        const Padding(padding: EdgeInsets.fromLTRB(24, 24, 24, 16), child: Row(children: [AppIcon(size: 40, shadow: false), SizedBox(width: 10), Wordmark(size: 22)])),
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
