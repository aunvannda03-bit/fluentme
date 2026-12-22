import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/utils/dates.dart';
import 'models.dart';

/// Overridden in main() with the loaded SharedPreferences instance.
final prefsProvider = Provider<SharedPreferences>((ref) => throw UnimplementedError('prefs not loaded'));

/// Immutable wrapper so Riverpod notifies listeners on every change.
class AppState {
  const AppState(this.data, this.revision);
  final AppData data;
  final int revision;
}

final appProvider = NotifierProvider<AppController, AppState>(AppController.new);

/// Local-first store. Each part is saved under its own key; English and
/// Chinese learning records are kept under separate keys.
class AppController extends Notifier<AppState> {
  static const _kProfile = 'fm.profile';
  static const _kEn = 'fm.lang.en';
  static const _kZh = 'fm.lang.zh';
  static const _kIelts = 'fm.ielts';
  static const _kHsk = 'fm.hsk';
  static const _kDone = 'fm.done';
  static const _kDrafts = 'fm.drafts';
  static const _kSeen = 'fm.seen';
  static const _kUpdated = 'fm.updated';
  static const _backupKeys = [_kProfile, _kEn, _kZh, _kIelts, _kHsk, _kDone, _kDrafts, _kSeen];

  /// Account whose data this phone holds (set after the first cloud sync).
  String? get ownerId => _prefs.getString('fm.owner');
  Future<void> setOwner(String id) => _prefs.setString('fm.owner', id);

  /// When local data last changed (ms since epoch), 0 if never.
  int get localUpdated => _prefs.getInt(_kUpdated) ?? 0;

  /// Whether this phone has real learning data (not just a fresh install).
  bool get hasLocalHistory =>
      data.en.log.isNotEmpty || data.zh.log.isNotEmpty || (data.drafts['friend.history'] ?? '').length > 10 || data.en.custom.isNotEmpty;

  /// Everything stored on this phone, for the private cloud backup.
  Map<String, Object?> exportAll() => {
        for (final k in _backupKeys) k: _read(k),
        '_updated': localUpdated,
      };

  /// Replaces local data with a cloud backup.
  Future<void> restoreAll(Map<String, dynamic> backup) async {
    for (final k in _backupKeys) {
      final v = backup[k];
      if (v == null) {
        await _prefs.remove(k);
      } else {
        await _prefs.setString(k, jsonEncode(v));
      }
    }
    final u = backup['_updated'];
    await _prefs.setInt(_kUpdated, u is num ? u.toInt() : DateTime.now().millisecondsSinceEpoch);
    state = AppState(_load(), state.revision + 1);
  }

  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  AppState build() => AppState(_load(), 0);

  AppData get data => state.data;

  Object? _read(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null; // corrupt value: start that part fresh
    }
  }

  AppData _load() {
    final done = <String, List<String>>{};
    final rawDone = _read(_kDone);
    if (rawDone is Map) {
      rawDone.forEach((k, v) {
        if (v is List) done['$k'] = [for (final x in v) '$x'];
      });
    }
    final drafts = <String, String>{};
    final rawDrafts = _read(_kDrafts);
    if (rawDrafts is Map) {
      rawDrafts.forEach((k, v) {
        if (v is String) drafts['$k'] = v;
      });
    }
    final seen = <String, List<String>>{};
    final rawSeen = _read(_kSeen);
    if (rawSeen is Map) {
      rawSeen.forEach((k, v) {
        if (v is List) seen['$k'] = [for (final x in v) '$x'];
      });
    }
    return AppData(
      seen: seen,
      profile: Profile.fromJson(_read(_kProfile)),
      en: LanguageRecord.fromJson(_read(_kEn)),
      zh: LanguageRecord.fromJson(_read(_kZh)),
      ielts: IeltsRecord.fromJson(_read(_kIelts)),
      hsk: HskRecord.fromJson(_read(_kHsk)),
      done: done,
      drafts: drafts,
    );
  }

  void _commit(Set<String> parts) {
    final d = data;
    for (final p in parts) {
      final value = switch (p) {
        _kProfile => d.profile.toJson(),
        _kEn => d.en.toJson(),
        _kZh => d.zh.toJson(),
        _kIelts => d.ielts.toJson(),
        _kHsk => d.hsk.toJson(),
        _kDone => d.done,
        _kDrafts => d.drafts,
        _kSeen => d.seen,
        _ => null,
      };
      if (value != null) _prefs.setString(p, jsonEncode(value));
    }
    _prefs.setInt(_kUpdated, DateTime.now().millisecondsSinceEpoch);
    state = AppState(d, state.revision + 1);
  }

  String _langKey(Lang l) => l == Lang.en ? _kEn : _kZh;

  // ---------------------------------------------------------------- profile
  void updateProfile(void Function(Profile p) change) {
    change(data.profile);
    final p = data.profile;
    p.enMinutes = p.enMinutes.clamp(0, 120);
    p.zhMinutes = p.zhMinutes.clamp(0, 120);
    p.ieltsTarget = p.ieltsTarget.clamp(1.0, 9.0);
    _commit({_kProfile});
  }

  // ------------------------------------------------------------- activities
  /// Records a finished activity. Minutes are the real elapsed time.
  void completeActivity({
    String? planKey,
    required Lang lang,
    required String skill,
    required String label,
    required DateTime start,
    double? score,
    double? max,
    ScoreSource? source,
  }) {
    final minutes = DateTime.now().difference(start).inSeconds / 60;
    final rec = data.of(lang);
    rec.log.add(LogEntry(
      time: DateTime.now(),
      lang: lang,
      skill: skill,
      label: label,
      minutes: minutes.round().clamp(1, 90),
      score: score,
      max: max,
      source: score == null ? null : source,
    ));
    if (rec.log.length > 1500) rec.log.removeRange(0, rec.log.length - 1500);
    final parts = {_langKey(lang)};
    if (planKey != null) {
      final today = dateKey(DateTime.now());
      final list = data.done.putIfAbsent(today, () => []);
      if (!list.contains(planKey)) list.add(planKey);
      final cutoff = dateKey(DateTime.now().subtract(const Duration(days: 60)));
      data.done.removeWhere((k, _) => k.compareTo(cutoff) < 0);
      parts.add(_kDone);
    }
    _commit(parts);
  }

  // ------------------------------------------------------------- flashcards
  static const intervalsDays = [0, 1, 2, 4, 8, 16, 32];

  /// grade: 0 = again, 1 = good, 2 = easy.
  void gradeCard(Lang lang, String word, int grade) {
    final srs = data.of(lang).srs;
    final card = srs[word] ?? SrsCard(box: 0, due: DateTime.now());
    card.box = grade == 0 ? 0 : (card.box + grade).clamp(0, intervalsDays.length - 1);
    card.due = grade == 0
        ? DateTime.now().add(const Duration(minutes: 10))
        : DateTime.now().add(Duration(days: intervalsDays[card.box]));
    srs[word] = card;
    _commit({_langKey(lang)});
  }

  // ------------------------------------------------------------ corrections
  void addCorrections(Lang lang, List<Correction> list) {
    if (list.isEmpty) return;
    final rec = data.of(lang);
    rec.corrections.insertAll(0, list);
    if (rec.corrections.length > 150) rec.corrections.removeRange(150, rec.corrections.length);
    for (final c in list) {
      final cat = c.category;
      if (cat != null && cat.isNotEmpty) rec.weak[cat] = (rec.weak[cat] ?? 0) + 1;
    }
    _commit({_langKey(lang)});
  }

  void noteWeaknesses(Lang lang, List<String> categories) {
    final rec = data.of(lang);
    for (final c in categories) {
      final k = c.trim().toLowerCase();
      if (k.isNotEmpty && k.length <= 40) rec.weak[k] = (rec.weak[k] ?? 0) + 1;
    }
    _commit({_langKey(lang)});
  }

  // --------------------------------------------------------------- sessions
  void saveSession(Lang lang, ChatSession s) {
    final list = data.of(lang).sessions;
    list.removeWhere((x) => x.id == s.id);
    s.updated = DateTime.now();
    if (s.messages.length > 80) s.messages.removeRange(0, s.messages.length - 80);
    list.insert(0, s);
    if (list.length > 25) list.removeRange(25, list.length);
    _commit({_langKey(lang)});
  }

  // ------------------------------------------------------------------ IELTS
  void setWritingBand(int task, double band) {
    if (task == 1) {
      data.ielts.task1 = band;
    } else {
      data.ielts.task2 = band;
    }
    _commit({_kIelts});
  }

  void addSpeakingBand(double band) {
    final sp = data.ielts.speaking..add(band);
    if (sp.length > 30) sp.removeRange(0, sp.length - 30);
    _commit({_kIelts});
  }

  void addOfficialIelts(OfficialIelts o) {
    data.ielts.official
      ..add(o)
      ..sort((a, b) => a.date.compareTo(b.date));
    _commit({_kIelts});
  }

  void addMockResult(MockResult m) {
    data.ielts.mocks.add(m);
    if (data.ielts.mocks.length > 20) data.ielts.mocks.removeAt(0);
    _commit({_kIelts});
  }

  // -------------------------------------------------------------------- HSK
  void setHskTarget(int level) {
    data.hsk.target = level.clamp(1, 9);
    _commit({_kHsk});
  }

  void addOfficialHsk(OfficialHsk o) {
    data.hsk.official.add(o);
    _commit({_kHsk});
  }

  // ----------------------------------------------------------------- drafts
  void setDraft(String key, String? value) {
    if (value == null || value.isEmpty) {
      data.drafts.remove(key);
    } else {
      data.drafts[key] = value;
    }
    _commit({_kDrafts});
  }

  // ---------------------------------------------------------- content rotation
  /// Remembers that an item from [pool] was shown (keeps the latest 300).
  void markSeen(String pool, Iterable<String> ids, {int cap = 300}) {
    final list = data.seen.putIfAbsent(pool, () => []);
    for (final id in ids) {
      list.remove(id);
      list.add(id);
    }
    if (list.length > cap) list.removeRange(0, list.length - cap);
    _commit({_kSeen});
  }

  void resetSeen(String pool) {
    data.seen.remove(pool);
    _commit({_kSeen});
  }

  // ------------------------------------------------------------ custom words
  bool addCustomWord(Lang lang, CustomWord w) {
    final list = data.of(lang).custom;
    if (list.any((x) => x.word.trim().toLowerCase() == w.word.trim().toLowerCase())) return false;
    list.insert(0, w);
    _commit({_langKey(lang)});
    return true;
  }

  void deleteCustomWord(Lang lang, String word) {
    data.of(lang).custom.removeWhere((x) => x.word == word);
    data.of(lang).srs.remove(word);
    _commit({_langKey(lang)});
  }

  // ------------------------------------------------------------------ reset
  Future<void> deleteEverything() async {
    for (final k in [_kProfile, _kEn, _kZh, _kIelts, _kHsk, _kDone, _kDrafts, _kSeen]) {
      await _prefs.remove(k);
    }
    state = AppState(AppData(), state.revision + 1);
  }
}
