import '../core/utils/dates.dart';
import '../core/utils/ielts.dart';
import 'models.dart';

/// One item of the daily plan.
class PlanItem {
  const PlanItem(this.key, this.lang, this.skill, this.baseMinutes, this.label, this.subtitle, this.route);
  final String key;
  final Lang lang;
  final String skill;
  final int baseMinutes;
  final String label;
  final String subtitle;
  final String route;
}

/// Default split from the FluentMe learning engine (per 30 minutes).
const planTemplate = [
  PlanItem('en-speaking', Lang.en, 'speaking', 8, 'Speaking', 'IELTS speaking practice', '/ielts/speaking'),
  PlanItem('en-listening', Lang.en, 'listening', 7, 'Listening', 'British conversation and questions', '/practice/en-listening'),
  PlanItem('en-reading', Lang.en, 'reading', 7, 'Reading', 'Academic passage and questions', '/practice/en-reading'),
  PlanItem('en-writing', Lang.en, 'writing', 8, 'Writing', 'IELTS writing with feedback', '/ielts/writing'),
  PlanItem('zh-pinyin', Lang.zh, 'pinyin', 5, 'Course lesson', 'Chinese from Zero: your next lesson', '/chinese/course'),
  PlanItem('zh-vocab', Lang.zh, 'vocabulary', 8, 'Vocabulary and characters', 'Flashcards with spaced repetition', '/flashcards/zh'),
  PlanItem('zh-listening', Lang.zh, 'listening', 7, 'Listening', 'Short Mandarin dialogue', '/practice/zh-listening'),
  PlanItem('zh-speaking', Lang.zh, 'speaking', 5, 'Speaking', 'Talk with your Chinese teacher', '/chat/zh'),
  PlanItem('zh-reading', Lang.zh, 'reading', 5, 'Reading and writing', 'Beginner text and characters', '/practice/zh-reading'),
];

/// Diplomacy and international-affairs activities that can replace some
/// IELTS items in the English half of the plan.
const dipPlanItems = [
  PlanItem('en-dip-speaking', Lang.en, 'speaking', 8, 'Diplomatic speaking', 'Negotiation and speaking simulator', '/diplomacy/simulator'),
  PlanItem('en-dip-vocab', Lang.en, 'vocabulary', 7, 'Diplomatic Dictionary', 'Diplomacy, UN, trade and policy terms', '/diplomacy/vocab'),
  PlanItem('en-dip-lab', Lang.en, 'reading', 7, 'Research Lab', 'Read and analyse an international issue', '/diplomacy/lab'),
  PlanItem('en-dip-writing', Lang.en, 'writing', 8, 'Policy writing', 'Brief, statement or formal letter', '/diplomacy/writing'),
];

/// English focus for the daily plan: 'ielts', 'balanced' or 'diplomacy'.
const planFocusLabels = {
  'ielts': 'IELTS Academic',
  'balanced': 'Balanced: IELTS + Diplomacy',
  'diplomacy': 'Diplomacy & International Affairs',
};

List<PlanItem> planItemsFor(String focus) {
  PlanItem en(String k) => [...planTemplate, ...dipPlanItems].firstWhere((i) => i.key == k);
  final english = switch (focus) {
    'diplomacy' => [en('en-dip-speaking'), en('en-dip-vocab'), en('en-dip-lab'), en('en-dip-writing')],
    'balanced' => [en('en-speaking'), en('en-dip-vocab'), en('en-listening'), en('en-dip-writing')],
    _ => [for (final i in planTemplate) if (i.lang == Lang.en) i],
  };
  return [...english, for (final i in planTemplate) if (i.lang == Lang.zh) i];
}

class Stats {
  Stats(this.d);
  final AppData d;

  String get focus => d.drafts['plan.focus'] ?? 'ielts';

  List<(PlanItem, int)> plan() {
    final p = d.profile;
    return [
      for (final i in planItemsFor(focus))
        if ((i.lang == Lang.en ? p.enMinutes : p.zhMinutes) > 0)
          (i, (i.baseMinutes * (i.lang == Lang.en ? p.enMinutes : p.zhMinutes) / 30).round().clamp(1, 120)),
    ];
  }

  Set<String> doneToday() => {...?d.done[dateKey(DateTime.now())]};

  Iterable<LogEntry> _all([Lang? lang]) =>
      lang == null ? [...d.en.log, ...d.zh.log] : d.of(lang).log;

  int minutesOn(DateTime day, [Lang? lang]) {
    final k = dateKey(day);
    return _all(lang).where((e) => dateKey(e.time) == k).fold(0, (a, e) => a + e.minutes);
  }

  int minutesToday([Lang? lang]) => minutesOn(DateTime.now(), lang);

  List<int> lastDays(int n, [Lang? lang]) {
    final now = DateTime.now();
    return [for (var i = n - 1; i >= 0; i--) minutesOn(now.subtract(Duration(days: i)), lang)];
  }

  Set<String> _activeDays() => {for (final e in _all()) dateKey(e.time)};

  int streak() {
    final days = _activeDays();
    var day = DateTime.now();
    if (!days.contains(dateKey(day))) day = day.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(dateKey(day))) {
      n++;
      day = day.subtract(const Duration(days: 1));
    }
    return n;
  }

  int longestStreak() {
    final days = _activeDays().toList()..sort();
    var best = 0, run = 0;
    DateTime? prev;
    for (final k in days) {
      final t = DateTime.parse(k);
      run = prev != null && t.difference(prev).inDays == 1 ? run + 1 : 1;
      if (run > best) best = run;
      prev = t;
    }
    return best;
  }

  /// Average % correct over the most recent objective results for a skill.
  int? percent(Lang lang, String skill, {int last = 5}) {
    final list = d.of(lang).log.where((e) => e.skill == skill && e.source == ScoreSource.objective && (e.max ?? 0) > 0).toList();
    if (list.isEmpty) return null;
    final recent = list.sublist(list.length > last ? list.length - last : 0);
    return (100 * recent.fold<double>(0, (a, e) => a + e.score! / e.max!) / recent.length).round();
  }

  double? latestAi(Lang lang, String skill) {
    final list = d.of(lang).log.where((e) => e.skill == skill && e.source == ScoreSource.aiEstimate);
    return list.isEmpty ? null : list.last.score;
  }

  double? writingBand() => writingEstimate(d.ielts.task1, d.ielts.task2);

  double? speakingBand() {
    final sp = d.ielts.speaking;
    if (sp.isEmpty) return null;
    final recent = sp.sublist(sp.length > 3 ? sp.length - 3 : 0);
    return roundBand(recent.reduce((a, b) => a + b) / recent.length);
  }

  int known(Lang lang) => d.of(lang).srs.values.where((c) => c.box >= 3).length;
  int studied(Lang lang) => d.of(lang).srs.length;

  List<MapEntry<String, int>> topWeak(Lang lang, [int n = 5]) {
    final list = d.of(lang).weak.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return list.take(n).toList();
  }

  int activities(Lang lang) => d.of(lang).log.length;
  int totalMinutes(Lang lang) => d.of(lang).log.fold(0, (a, e) => a + e.minutes);
}
