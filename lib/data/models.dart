// FluentMe data models. Plain classes with hand-written JSON so the project
// needs no code generation step.

enum Lang { en, zh }

/// Where a score came from. Always shown next to the score in the UI.
enum ScoreSource { objective, aiEstimate, official }

extension LangX on Lang {
  String get label => this == Lang.en ? 'English' : 'Chinese';
  String get key => name;
}

T? _enumOr<T extends Enum>(List<T> values, Object? name) {
  for (final v in values) {
    if (v.name == name) return v;
  }
  return null;
}

double? _d(Object? v) => v is num ? v.toDouble() : null;

class LogEntry {
  LogEntry({
    required this.time,
    required this.lang,
    required this.skill,
    required this.label,
    required this.minutes,
    this.score,
    this.max,
    this.source,
  });

  final DateTime time;
  final Lang lang;
  final String skill;
  final String label;
  final int minutes;
  final double? score;
  final double? max;
  final ScoreSource? source;

  Map<String, dynamic> toJson() => {
        't': time.millisecondsSinceEpoch,
        'l': lang.name,
        's': skill,
        'n': label,
        'm': minutes,
        if (score != null) 'sc': score,
        if (max != null) 'mx': max,
        if (source != null) 'src': source!.name,
      };

  static LogEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final lang = _enumOr(Lang.values, j['l']);
    if (lang == null || j['t'] is! int) return null;
    return LogEntry(
      time: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
      lang: lang,
      skill: '${j['s'] ?? ''}',
      label: '${j['n'] ?? ''}',
      minutes: (j['m'] as num?)?.toInt() ?? 0,
      score: _d(j['sc']),
      max: _d(j['mx']),
      source: _enumOr(ScoreSource.values, j['src']),
    );
  }
}

class Correction {
  Correction({
    required this.original,
    required this.corrected,
    this.explanation = '',
    this.natural,
    this.pinyin,
    this.category,
    this.from,
    DateTime? time,
  }) : time = time ?? DateTime.now();

  final String original;
  final String corrected;
  final String explanation;
  final String? natural;
  final String? pinyin;
  final String? category;
  final String? from;
  final DateTime time;

  Map<String, dynamic> toJson() => {
        'o': original,
        'c': corrected,
        'e': explanation,
        if (natural != null) 'nat': natural,
        if (pinyin != null) 'py': pinyin,
        if (category != null) 'cat': category,
        if (from != null) 'f': from,
        't': time.millisecondsSinceEpoch,
      };

  static Correction? fromJson(Object? j) {
    if (j is! Map || j['o'] is! String || j['c'] is! String) return null;
    return Correction(
      original: j['o'] as String,
      corrected: j['c'] as String,
      explanation: '${j['e'] ?? ''}',
      natural: j['nat'] as String?,
      pinyin: j['py'] as String?,
      category: j['cat'] as String?,
      from: j['f'] as String?,
      time: j['t'] is int ? DateTime.fromMillisecondsSinceEpoch(j['t'] as int) : null,
    );
  }

  /// Parses a correction from an AI response, or returns null if incomplete.
  static Correction? fromAi(Object? j, {String? from}) {
    if (j is! Map) return null;
    final o = j['original'], c = j['corrected'];
    if (o is! String || c is! String || o.trim().isEmpty || c.trim().isEmpty) return null;
    String? s(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
    return Correction(
      original: o.trim(),
      corrected: c.trim(),
      explanation: s(j['explanation']) ?? '',
      natural: s(j['natural']),
      pinyin: s(j['pinyin']),
      category: s(j['category'])?.toLowerCase(),
      from: from,
    );
  }
}

class ChatMessage {
  ChatMessage({
    required this.fromLearner,
    required this.text,
    this.pinyin,
    this.english,
    List<Correction>? corrections,
    List<String>? words,
  })  : corrections = corrections ?? [],
        words = words ?? [];

  final bool fromLearner;
  final String text;
  final String? pinyin;
  final String? english;
  final List<Correction> corrections;
  final List<String> words;

  Map<String, dynamic> toJson() => {
        'u': fromLearner,
        'x': text,
        if (pinyin != null) 'py': pinyin,
        if (english != null) 'en': english,
        if (corrections.isNotEmpty) 'c': corrections.map((c) => c.toJson()).toList(),
        if (words.isNotEmpty) 'w': words,
      };

  static ChatMessage? fromJson(Object? j) {
    if (j is! Map || j['x'] is! String) return null;
    return ChatMessage(
      fromLearner: j['u'] == true,
      text: j['x'] as String,
      pinyin: j['py'] as String?,
      english: j['en'] as String?,
      corrections: [
        for (final c in (j['c'] as List? ?? const [])) ?Correction.fromJson(c),
      ],
      words: [for (final w in (j['w'] as List? ?? const [])) '$w'],
    );
  }
}

class ChatSession {
  ChatSession({
    required this.id,
    required this.title,
    required this.scenario,
    required this.updated,
    List<ChatMessage>? messages,
  }) : messages = messages ?? [];

  final String id;
  final String title;
  final String scenario;
  DateTime updated;
  final List<ChatMessage> messages;

  Map<String, dynamic> toJson() => {
        'id': id,
        'ti': title,
        'sc': scenario,
        'up': updated.millisecondsSinceEpoch,
        'm': messages.map((m) => m.toJson()).toList(),
      };

  static ChatSession? fromJson(Object? j) {
    if (j is! Map || j['id'] is! String) return null;
    return ChatSession(
      id: j['id'] as String,
      title: '${j['ti'] ?? ''}',
      scenario: '${j['sc'] ?? ''}',
      updated: DateTime.fromMillisecondsSinceEpoch((j['up'] as num?)?.toInt() ?? 0),
      messages: [for (final m in (j['m'] as List? ?? const [])) ?ChatMessage.fromJson(m)],
    );
  }
}

class SrsCard {
  SrsCard({required this.box, required this.due});
  int box;
  DateTime due;

  Map<String, dynamic> toJson() => {'b': box, 'd': due.millisecondsSinceEpoch};
  static SrsCard? fromJson(Object? j) => j is Map && j['b'] is int && j['d'] is int
      ? SrsCard(box: j['b'] as int, due: DateTime.fromMillisecondsSinceEpoch(j['d'] as int))
      : null;
}

/// A word the learner added to their own flashcards.
class CustomWord {
  CustomWord({required this.word, required this.meaning, this.pinyin, this.example, DateTime? added})
      : added = added ?? DateTime.now();
  final String word;
  final String meaning;
  final String? pinyin;
  final String? example;
  final DateTime added;

  Map<String, dynamic> toJson() => {
        'w': word,
        'm': meaning,
        if (pinyin != null) 'py': pinyin,
        if (example != null) 'ex': example,
        'a': added.millisecondsSinceEpoch,
      };

  static CustomWord? fromJson(Object? j) {
    if (j is! Map || j['w'] is! String || j['m'] is! String) return null;
    return CustomWord(
      word: j['w'] as String,
      meaning: j['m'] as String,
      pinyin: j['py'] as String?,
      example: j['ex'] as String?,
      added: j['a'] is int ? DateTime.fromMillisecondsSinceEpoch(j['a'] as int) : null,
    );
  }
}

/// Everything recorded for one language. English and Chinese are stored under
/// separate keys and never share a record.
class LanguageRecord {
  LanguageRecord({
    List<LogEntry>? log,
    Map<String, SrsCard>? srs,
    List<ChatSession>? sessions,
    List<Correction>? corrections,
    Map<String, int>? weak,
    List<CustomWord>? custom,
  })  : log = log ?? [],
        srs = srs ?? {},
        sessions = sessions ?? [],
        corrections = corrections ?? [],
        weak = weak ?? {},
        custom = custom ?? [];

  final List<LogEntry> log;
  final Map<String, SrsCard> srs;
  final List<ChatSession> sessions;
  final List<Correction> corrections;
  final Map<String, int> weak;
  final List<CustomWord> custom;

  Map<String, dynamic> toJson() => {
        'custom': custom.map((c) => c.toJson()).toList(),
        'log': log.map((e) => e.toJson()).toList(),
        'srs': srs.map((k, v) => MapEntry(k, v.toJson())),
        'ses': sessions.map((s) => s.toJson()).toList(),
        'cor': corrections.map((c) => c.toJson()).toList(),
        'weak': weak,
      };

  static LanguageRecord fromJson(Object? j) {
    if (j is! Map) return LanguageRecord();
    final srs = <String, SrsCard>{};
    final rawSrs = j['srs'];
    if (rawSrs is Map) {
      rawSrs.forEach((k, v) {
        final c = SrsCard.fromJson(v);
        if (c != null) srs['$k'] = c;
      });
    }
    final weak = <String, int>{};
    final rawWeak = j['weak'];
    if (rawWeak is Map) {
      rawWeak.forEach((k, v) {
        if (v is int) weak['$k'] = v;
      });
    }
    return LanguageRecord(
      log: [for (final e in (j['log'] as List? ?? const [])) ?LogEntry.fromJson(e)],
      srs: srs,
      sessions: [for (final s in (j['ses'] as List? ?? const [])) ?ChatSession.fromJson(s)],
      corrections: [for (final c in (j['cor'] as List? ?? const [])) ?Correction.fromJson(c)],
      weak: weak,
      custom: [for (final c in (j['custom'] as List? ?? const [])) ?CustomWord.fromJson(c)],
    );
  }
}

class Profile {
  Profile({
    this.name = '',
    this.enLevel = 'B1–B2',
    this.ieltsTarget = 7.5,
    this.enMinutes = 30,
    this.zhMinutes = 30,
    this.zhDisplay = 'full',
    this.speechRate = 1.0,
    this.autoSpeak = true,
    this.onboarded = false,
    this.darkMode = 'system',
    this.accent = 'en-GB',
  });

  String name;
  String enLevel;
  double ieltsTarget;
  int enMinutes;
  int zhMinutes;

  /// 'full' = characters + pinyin + English, 'py' = characters + pinyin,
  /// 'hz' = characters only.
  String zhDisplay;
  double speechRate;
  bool autoSpeak;
  bool onboarded;
  String darkMode;

  /// English voice and speech recognition: 'en-GB' (British) or 'en-US'.
  String accent;

  int get dailyGoal => enMinutes + zhMinutes;

  Map<String, dynamic> toJson() => {
        'name': name,
        'enLevel': enLevel,
        'ieltsTarget': ieltsTarget,
        'enMin': enMinutes,
        'zhMin': zhMinutes,
        'zhDisplay': zhDisplay,
        'rate': speechRate,
        'autoSpeak': autoSpeak,
        'onboarded': onboarded,
        'dark': darkMode,
        'accent': accent,
      };

  static Profile fromJson(Object? j) {
    if (j is! Map) return Profile();
    return Profile(
      name: '${j['name'] ?? ''}',
      enLevel: '${j['enLevel'] ?? 'B1–B2'}',
      ieltsTarget: _d(j['ieltsTarget']) ?? 7.5,
      enMinutes: (j['enMin'] as num?)?.toInt() ?? 30,
      zhMinutes: (j['zhMin'] as num?)?.toInt() ?? 30,
      zhDisplay: '${j['zhDisplay'] ?? 'full'}',
      speechRate: _d(j['rate']) ?? 1.0,
      autoSpeak: j['autoSpeak'] != false,
      onboarded: j['onboarded'] == true,
      darkMode: '${j['dark'] ?? 'system'}',
      accent: j['accent'] == 'en-US' ? 'en-US' : 'en-GB',
    );
  }
}

class OfficialIelts {
  OfficialIelts({required this.date, required this.l, required this.r, required this.w, required this.s});
  final String date;
  final double l, r, w, s;
  Map<String, dynamic> toJson() => {'d': date, 'l': l, 'r': r, 'w': w, 's': s};
  static OfficialIelts? fromJson(Object? j) {
    if (j is! Map) return null;
    final l = _d(j['l']), r = _d(j['r']), w = _d(j['w']), s = _d(j['s']);
    if (l == null || r == null || w == null || s == null) return null;
    return OfficialIelts(date: '${j['d'] ?? ''}', l: l, r: r, w: w, s: s);
  }
}

/// Result of a FluentMe mock test. Listening and reading are short practice
/// sections, so they are stored as percentages, never converted to bands.
class MockResult {
  MockResult({
    required this.date,
    this.listeningPct,
    this.readingPct,
    this.writingBand,
    this.speakingBand,
    List<String>? strengths,
    List<String>? weaknesses,
  })  : strengths = strengths ?? [],
        weaknesses = weaknesses ?? [];

  final DateTime date;
  final int? listeningPct;
  final int? readingPct;
  final double? writingBand;
  final double? speakingBand;
  final List<String> strengths;
  final List<String> weaknesses;

  Map<String, dynamic> toJson() => {
        'd': date.millisecondsSinceEpoch,
        'lp': listeningPct,
        'rp': readingPct,
        'wb': writingBand,
        'sb': speakingBand,
        'st': strengths,
        'wk': weaknesses,
      };

  static MockResult? fromJson(Object? j) {
    if (j is! Map || j['d'] is! int) return null;
    return MockResult(
      date: DateTime.fromMillisecondsSinceEpoch(j['d'] as int),
      listeningPct: (j['lp'] as num?)?.toInt(),
      readingPct: (j['rp'] as num?)?.toInt(),
      writingBand: _d(j['wb']),
      speakingBand: _d(j['sb']),
      strengths: [for (final s in (j['st'] as List? ?? const [])) '$s'],
      weaknesses: [for (final s in (j['wk'] as List? ?? const [])) '$s'],
    );
  }
}

class IeltsRecord {
  IeltsRecord({this.task1, this.task2, List<double>? speaking, List<OfficialIelts>? official, List<MockResult>? mocks})
      : speaking = speaking ?? [],
        official = official ?? [],
        mocks = mocks ?? [];

  double? task1;
  double? task2;
  final List<double> speaking;
  final List<OfficialIelts> official;
  final List<MockResult> mocks;

  Map<String, dynamic> toJson() => {
        't1': task1,
        't2': task2,
        'sp': speaking,
        'off': official.map((o) => o.toJson()).toList(),
        'mock': mocks.map((m) => m.toJson()).toList(),
      };

  static IeltsRecord fromJson(Object? j) {
    if (j is! Map) return IeltsRecord();
    return IeltsRecord(
      task1: _d(j['t1']),
      task2: _d(j['t2']),
      speaking: [for (final s in (j['sp'] as List? ?? const [])) ?_d(s)],
      official: [for (final o in (j['off'] as List? ?? const [])) ?OfficialIelts.fromJson(o)],
      mocks: [for (final m in (j['mock'] as List? ?? const [])) ?MockResult.fromJson(m)],
    );
  }
}

class OfficialHsk {
  OfficialHsk({required this.level, required this.score, required this.date});
  final int level;
  final String score;
  final String date;
  Map<String, dynamic> toJson() => {'lv': level, 'sc': score, 'd': date};
  static OfficialHsk? fromJson(Object? j) => j is Map && j['lv'] is int
      ? OfficialHsk(level: j['lv'] as int, score: '${j['sc'] ?? ''}', date: '${j['d'] ?? ''}')
      : null;
}

class HskRecord {
  HskRecord({this.target = 1, List<OfficialHsk>? official}) : official = official ?? [];
  int target;
  final List<OfficialHsk> official;
  Map<String, dynamic> toJson() => {'tg': target, 'off': official.map((o) => o.toJson()).toList()};
  static HskRecord fromJson(Object? j) {
    if (j is! Map) return HskRecord();
    return HskRecord(
      target: (j['tg'] as num?)?.toInt() ?? 1,
      official: [for (final o in (j['off'] as List? ?? const [])) ?OfficialHsk.fromJson(o)],
    );
  }
}

/// The whole app state. Mutated only through AppController.
class AppData {
  AppData({
    Profile? profile,
    LanguageRecord? en,
    LanguageRecord? zh,
    IeltsRecord? ielts,
    HskRecord? hsk,
    Map<String, List<String>>? done,
    Map<String, String>? drafts,
    Map<String, List<String>>? seen,
  })  : profile = profile ?? Profile(),
        en = en ?? LanguageRecord(),
        zh = zh ?? LanguageRecord(),
        ielts = ielts ?? IeltsRecord(),
        hsk = hsk ?? HskRecord(),
        done = done ?? {},
        drafts = drafts ?? {},
        seen = seen ?? {};

  final Profile profile;
  final LanguageRecord en;
  final LanguageRecord zh;
  final IeltsRecord ielts;
  final HskRecord hsk;

  /// Plan items completed, by local date key (yyyy-mm-dd).
  final Map<String, List<String>> done;
  final Map<String, String> drafts;

  /// Practice items already shown, by pool (e.g. 'ielts.p1'), so the app can
  /// rotate content instead of repeating it.
  final Map<String, List<String>> seen;

  LanguageRecord of(Lang l) => l == Lang.en ? en : zh;
}
