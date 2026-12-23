import 'dart:convert';
import 'package:material_ui/material_ui.dart' show Icons;

import 'package:fluentme/core/utils/ielts.dart';
import 'package:fluentme/data/content/chinese_content.dart';
import 'package:fluentme/data/content/english_content.dart';
import 'package:fluentme/data/content/practice.dart';
import 'package:fluentme/data/models.dart';
import 'package:fluentme/data/stats.dart';
import 'package:fluentme/data/fresh.dart';
import 'package:fluentme/data/content/chinese_course.dart';
import 'package:fluentme/data/content/diplomacy_content.dart';
import 'package:fluentme/features/english/pronunciation_screen.dart';
import 'package:fluentme/core/services/voice_services.dart';
import 'package:fluentme/data/content/grammar_test.dart';
import 'package:fluentme/features/games/games_screens.dart';
import 'package:fluentme/features/games/learn_play.dart';
import 'package:fluentme/data/word_hour.dart';
import 'package:fluentme/data/content/foundations_content.dart';
import 'package:fluentme/features/english/foundations_screens.dart' show expressionQuestions;
import 'package:fluentme/data/content/conference_content.dart';
import 'package:fluentme/features/diplomacy/conference_screen.dart' show conferenceVoices;
import 'package:fluentme/features/diplomacy/conference_editor.dart' show conferenceList;
import 'package:fluentme/features/library/library_screens.dart' show generalTopics, librarySubs;
import 'package:fluentme/features/ielts/ielts_exam_screen.dart';
import 'package:fluentme/data/content/fluency_content.dart';
import 'package:fluentme/features/practice/flashcards_screen.dart' show deckFor;
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IELTS rounding', () {
    test('rounds to the nearest half band, .25 and .75 rounding up', () {
      expect(roundBand(6.125), 6.0);
      expect(roundBand(6.25), 6.5);
      expect(roundBand(6.375), 6.5);
      expect(roundBand(6.75), 7.0);
      expect(roundBand(6.625), 6.5);
    });

    test('overall band averages four skills', () {
      expect(overallBand(6.5, 6.5, 5.0, 7.0), 6.5); // 6.25 -> 6.5
      expect(overallBand(4.0, 3.5, 4.0, 4.0), 4.0); // 3.875 -> 4.0
      expect(overallBand(6.0, 6.0, 6.0, 6.5), 6.0); // 6.125 -> 6.0
    });

    test('writing estimate weights Task 2 twice', () {
      expect(writingEstimate(6.0, 7.0), 6.5); // 20/3 = 6.67 -> 6.5
      expect(writingEstimate(5.0, 7.0), 6.5); // 19/3 = 6.33 -> 6.5
      expect(writingEstimate(null, 7.0), isNull);
    });

    test('band validation', () {
      expect(isValidBand(7.5), isTrue);
      expect(isValidBand('6.5'), isTrue);
      expect(isValidBand(9.5), isFalse);
      expect(isValidBand(null), isFalse);
    });
  });

  group('Models', () {
    test('language record survives a JSON round trip', () {
      final rec = LanguageRecord()
        ..log.add(LogEntry(time: DateTime(2026, 12, 20, 9), lang: Lang.zh, skill: 'pinyin', label: 'Tones', minutes: 5, score: 8, max: 10, source: ScoreSource.objective))
        ..srs['你好'] = SrsCard(box: 2, due: DateTime(2026, 12, 22))
        ..corrections.add(Correction(original: '我是学生吗', corrected: '你是学生吗', category: 'pronouns'))
        ..weak['pronouns'] = 2;
      final back = LanguageRecord.fromJson(jsonDecode(jsonEncode(rec.toJson())));
      expect(back.log.single.score, 8);
      expect(back.log.single.source, ScoreSource.objective);
      expect(back.srs['你好']!.box, 2);
      expect(back.corrections.single.corrected, '你是学生吗');
      expect(back.weak['pronouns'], 2);
    });

    test('corrupt or partial JSON falls back safely', () {
      expect(LanguageRecord.fromJson('nonsense').log, isEmpty);
      expect(Profile.fromJson({'ieltsTarget': 'x'}).ieltsTarget, 7.5);
      expect(LogEntry.fromJson({'l': 'fr', 't': 1}), isNull);
    });

    test('AI corrections are validated', () {
      expect(Correction.fromAi({'original': 'I goed', 'corrected': 'I went', 'category': 'Past Tense'})!.category, 'past tense');
      expect(Correction.fromAi({'original': '', 'corrected': 'x'}), isNull);
      expect(Correction.fromAi('bad'), isNull);
    });

    test('AI practice sets are validated', () {
      final ok = PracticeSet.fromAi({
        'title': 'T',
        'passage': 'P',
        'questions': [
          for (var i = 0; i < 3; i++) {'q': 'Q$i', 'options': ['a', 'b'], 'answer': 1, 'explanation': 'e'},
        ],
      }, Lang.en, 'reading');
      expect(ok, isNotNull);
      final badAnswer = PracticeSet.fromAi({
        'questions': [
          for (var i = 0; i < 3; i++) {'q': 'Q', 'options': ['a', 'b'], 'answer': 5},
        ],
      }, Lang.en, 'reading');
      expect(badAnswer, isNull);
      final listeningWithoutLines = PracticeSet.fromAi({
        'questions': [
          for (var i = 0; i < 3; i++) {'q': 'Q', 'options': ['a', 'b'], 'answer': 0},
        ],
      }, Lang.en, 'listening');
      expect(listeningWithoutLines, isNull);
    });
  });

  group('Stats', () {
    test('daily plan splits 30 + 30 minutes as specified', () {
      final plan = Stats(AppData()).plan();
      int sum(Lang l) => plan.where((e) => e.$1.lang == l).fold(0, (a, e) => a + e.$2);
      expect(sum(Lang.en), 30);
      expect(sum(Lang.zh), 30);
    });

    test('plan scales and drops a language set to zero minutes', () {
      final d = AppData(profile: Profile(enMinutes: 60, zhMinutes: 0));
      final plan = Stats(d).plan();
      expect(plan.every((e) => e.$1.lang == Lang.en), isTrue);
      expect(plan.fold(0, (a, e) => a + e.$2), 60);
    });

    test('streak counts consecutive days across both languages', () {
      final now = DateTime.now();
      final d = AppData();
      LogEntry e(int daysAgo, Lang l) => LogEntry(time: now.subtract(Duration(days: daysAgo)), lang: l, skill: 'reading', label: 'x', minutes: 5);
      d.en.log.addAll([e(0, Lang.en), e(2, Lang.en), e(5, Lang.en)]);
      d.zh.log.addAll([e(1, Lang.zh), e(4, Lang.zh), e(6, Lang.zh)]);
      final st = Stats(d);
      expect(st.streak(), 3);
      expect(st.longestStreak(), 3);
    });

    test('percent uses only objective scores', () {
      final d = AppData();
      d.en.log.addAll([
        LogEntry(time: DateTime.now(), lang: Lang.en, skill: 'reading', label: 'a', minutes: 5, score: 3, max: 6, source: ScoreSource.objective),
        LogEntry(time: DateTime.now(), lang: Lang.en, skill: 'reading', label: 'b', minutes: 5, score: 6, max: 6, source: ScoreSource.objective),
        LogEntry(time: DateTime.now(), lang: Lang.en, skill: 'reading', label: 'c', minutes: 5, score: 7, max: 9, source: ScoreSource.aiEstimate),
      ]);
      expect(Stats(d).percent(Lang.en, 'reading'), 75);
      expect(Stats(d).percent(Lang.zh, 'reading'), isNull);
    });
  });

  group('Built-in content', () {
    test('every built-in question has a valid answer', () {
      for (final s in [...englishReadingSets, ...englishListeningSets, englishGrammarSet, ...chineseReadingSets, ...chineseListeningSets, chineseGrammarSet]) {
        for (final q in s.questions) {
          expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: '${s.title}: ${q.prompt}');
        }
        if (s.skill == 'listening') expect(s.lines, isNotEmpty);
      }
    });

    test('tone sets have four tones each', () {
      for (final set in toneSets) {
        expect(set, hasLength(4));
      }
    });
  });

  group('Content rotation', () {
    test('unseen items come first, then the least recently seen', () {
      final items = ['a', 'b', 'c', 'd'];
      final (first, exhausted1) = pickFresh(items, ['a', 'b'], (x) => x, n: 2);
      expect(first.toSet(), {'c', 'd'});
      expect(exhausted1, isFalse);
      final (second, exhausted2) = pickFresh(items, ['b', 'c', 'd', 'a'], (x) => x, n: 2);
      expect(exhausted2, isTrue);
      expect(second, ['b', 'c']); // oldest seen first
    });

    test('a full speaking bank cycles through every question before repeating', () {
      final seen = <String>[];
      final shown = <String>{};
      for (var i = 0; i < speakingPart1.length ~/ 3; i++) {
        final (pick, _) = pickFresh(speakingPart1, seen, textId, n: 3);
        for (final q in pick) {
          expect(shown.add(q), isTrue, reason: 'repeated: $q');
          seen.add(textId(q));
        }
      }
    });

    test('text ids are stable and distinct', () {
      expect(textId('hello'), textId('hello'));
      expect(textId('hello'), isNot(textId('hello!')));
    });
  });

  group('Custom words and settings', () {
    test('custom words join the flashcard deck and survive JSON', () {
      final d = AppData();
      d.zh.custom.add(CustomWord(word: '咖啡', meaning: 'coffee', pinyin: 'kāfēi'));
      final deck = deckFor(d, Lang.zh);
      expect(deck.first.word, '咖啡');
      expect(deck.length, chineseWords.length + 1);
      final back = LanguageRecord.fromJson(jsonDecode(jsonEncode(d.zh.toJson())));
      expect(back.custom.single.pinyin, 'kāfēi');
      expect(deckFor(d, Lang.en).length, englishWords.length);
    });

    test('accent setting round-trips and defaults to British', () {
      expect(Profile.fromJson({}).accent, 'en-GB');
      expect(Profile.fromJson(Profile(accent: 'en-US').toJson()).accent, 'en-US');
      expect(Profile.fromJson({'accent': 'xx'}).accent, 'en-GB');
    });

    test('fluency config round-trips', () {
      const c = FluencyConfig(topicId: 'negotiation', level: 'advanced', mode: FluencyMode.roleplay, teacher: 'ielts', accent: 'en-US', minutes: 15);
      final back = FluencyConfig.fromJson(jsonDecode(jsonEncode(c.toJson())))!;
      expect(back.topic.title, 'Negotiation & Persuasion');
      expect(back.mode, FluencyMode.roleplay);
      expect(back.minutes, 15);
      expect(back.scenario, isNull);
      expect(fluencyTopics.map((t) => t.id).toSet(), hasLength(fluencyTopics.length));
      final sim = FluencyConfig.fromJson(jsonDecode(jsonEncode(c.copyWith(scenario: 'Trade talks').toJson())))!;
      expect(sim.scenario, 'Trade talks');
    });

    test('diplomacy terms are complete and unique', () {
      expect(dipTerms.length, greaterThanOrEqualTo(40));
      expect(dipTerms.map((t) => t.term.toLowerCase()).toSet(), hasLength(dipTerms.length));
      for (final t in dipTerms) {
        expect(t.def, isNotEmpty, reason: t.term);
        expect(t.km, isNotEmpty, reason: t.term);
        expect(t.ipa.startsWith('/') && t.ipa.endsWith('/'), isTrue, reason: t.term);
        expect(const ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'], contains(t.cefr), reason: t.term);
        expect(t.examples, isNotEmpty, reason: t.term);
      }
      for (final c in DipCat.values) {
        expect(dipTerms.where((t) => t.cat == c), isNotEmpty, reason: c.name);
      }
      for (final s in simScenarios) {
        expect(fluencyTopics.any((t) => t.id == s.topicId), isTrue, reason: s.title);
      }
    });

    test('Chinese course is well formed', () {
      final ids = <String>{};
      expect(chineseCourse, hasLength(5));
      for (final st in chineseCourse) {
        expect(st.lessons, isNotEmpty, reason: st.title);
        for (final l in st.lessons) {
          expect(ids.add(l.id), isTrue, reason: 'duplicate ${l.id}');
          expect(lessonById(l.id), same(l));
          for (final b in l.blocks) {
            for (final q in b.quiz) {
              expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: q.q);
            }
            for (final i in b.items) {
              expect(i.pinyin, isNotEmpty, reason: i.hanzi);
            }
          }
        }
      }
    });

    test('pronunciation alignment marks missed words', () {
      expect(alignWords(['the', 'three', 'reports'], ['the', 'tree', 'reports']), [true, false, true]);
      expect(alignWords(['a', 'b'], []), [false, false]);
    });

    test('games build valid rounds and clean hangman answers', () {
      for (final m in ['vocab', 'dictionary', 'khmer', 'facts', 'mixed']) {
        final qs = buildQuiz(m, const []);
        expect(qs, hasLength(10), reason: m);
        for (final q in qs) {
          expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: q.q);
          expect(q.options.toSet(), hasLength(q.options.length), reason: q.q);
        }
      }
      for (final (q, o, a) in diplomacyFacts) {
        expect(a, inInclusiveRange(0, o.length - 1), reason: q);
      }
      expect(cleanAnswer(' de-escalation '), 'DE-ESCALATION');
      expect(cleanAnswer('Member State'), 'MEMBER STATE');
      expect(cleanAnswer('communiqué'), isNull);
      expect(builtInWords('dictionary'), isNotEmpty);
      expect(builtInWords('vocab'), isNotEmpty);
    });

    test('IELTS exam marking and bands', () {
      expect(answerMatches(' The Market ', 'market', const []), isTrue);
      expect(answerMatches('colour', 'color', const ['colour']), isTrue);
      expect(answerMatches('NOT GIVEN', 'NOT GIVEN', const []), isTrue);
      expect(answerMatches('', 'x', const []), isFalse);
      expect(bandFromRaw(40, listening: true), 9.0);
      expect(bandFromRaw(30, listening: false), 7.0);
      expect(bandFromRaw(23, listening: true), 6.0);
      final s = parseSection({'title': 't', 'passage': 'p', 'groups': [
        {'type': 'tfng', 'instructions': 'i', 'questions': [{'q': 'a', 'answer': 'TRUE'}, {'q': 'b', 'answer': 'FALSE'}]},
      ]}, 14, listening: false);
      expect(s.questions.map((q) => q.number), [14, 15]);
    });

    test('grammar test has 50 valid questions and quiz counts', () {
      expect(grammarTest, hasLength(50));
      for (final q in grammarTest) {
        expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: q.q);
      }
      expect(buildQuiz('mixed', const [], count: 50), hasLength(50));
      expect(buildQuiz('facts', const [], count: 50), hasLength(50));
      expect(buildQuiz('vocab', const [], count: 50), hasLength(50));
    });

    test('speech is split so the first sentence plays first', () {
      final parts = NaturalVoice.splitForSpeech('Hello there! How was your day? I hope work was not too tiring. Tell me more.');
      expect(parts.first, 'Hello there!');
      expect(parts.join(' '), 'Hello there! How was your day? I hope work was not too tiring. Tell me more.');
      expect(NaturalVoice.splitForSpeech('No punctuation here'), ['No punctuation here']);
    });

    test('plan focus swaps English items and keeps 30 minutes', () {
      for (final f in planFocusLabels.keys) {
        final items = planItemsFor(f);
        expect(items.where((i) => i.lang == Lang.en).fold(0, (a, i) => a + i.baseMinutes), 30, reason: f);
        expect(items.where((i) => i.lang == Lang.zh).fold(0, (a, i) => a + i.baseMinutes), 30, reason: f);
        expect(items.map((i) => i.key).toSet(), hasLength(items.length), reason: f);
      }
      final d = AppData();
      d.drafts['plan.focus'] = 'diplomacy';
      expect(Stats(d).plan().map((e) => e.$1.key), contains('en-dip-lab'));
    });
  });

  group('Learn & Play', () {
    test('quiz topics are in the requested order', () {
      expect([for (final m in quizModes) m.$1], ['mixed', 'vocab', 'facts', 'dictionary', 'general']);
      expect([for (final m in hangmanSources) m.$1], ['all', 'vocab', 'dictionary', 'general']);
    });
    test('every General Knowledge topic matches a library sub-topic', () {
      expect([for (final m in generalModes) m.$1.substring(4)], generalTopics.keys.toList());
      expect(generalModes.every((m) => isLibraryQuiz(m.$1)), isTrue);
      expect(isLibraryQuiz('vocab'), isFalse);
      expect(quizLabel('gen-asean'), 'ASEAN');
      expect(quizLabel('khmer'), 'Khmer ↔ English');
      expect(librarySubs('general'), same(generalTopics));
    });
    test('Diplomatic Dictionary mixes Khmer ↔ English questions', () {
      final qs = buildQuiz('dictionary', const [], count: 50);
      expect(qs.length, 50);
      expect(qs.any((q) => q.tag == 'Khmer'), isTrue);
    });
    test('stars', () {
      expect([0, 50, 75, 90].map(quizStars), [0, 1, 2, 3]);
      expect([0, 3, 7, 12].map(hangmanStars), [0, 1, 2, 3]);
    });
  });

  group('Conference simulator', () {
    test('four new types, each with scenarios, a moderator and distinct seats', () {
      expect([for (final t in conferenceTypes) t.title], ['Multilateral Negotiation', 'International Dispute Resolution', 'Peace Negotiation & Mediation', 'Diplomatic Crisis Simulation']);
      for (final t in conferenceTypes) {
        expect(t.scenarios, isNotEmpty);
        for (final sc in t.scenarios) {
          expect(sc.roles.where((r) => r.moderator), hasLength(1), reason: sc.title);
          expect(sc.seats.length, greaterThanOrEqualTo(4), reason: sc.title);
          expect({for (final r in sc.roles) r.id}, hasLength(sc.roles.length), reason: sc.title);
          expect(sc.objectives, isNotEmpty);
          final voices = conferenceVoices(sc);
          expect(voices.keys.toSet(), {for (final r in sc.roles) r.id});
        }
      }
    });
    test('existing bilateral scenarios are unchanged', () {
      expect(simScenarios.map((s) => s.title), contains('Crisis discussion'));
      expect(simScenarios, hasLength(7));
    });
  });
  group('No repeats', () {
    test('fresh questions come before seen ones, oldest seen next', () {
      final all = quizCandidates('facts', const []);
      final seen = [for (final q in all.take(all.length - 3)) quizId(q.q)];
      final order = freshFirst(all, seen);
      final firstThree = {for (final q in order.take(3)) quizId(q.q)};
      expect(firstThree.intersection(seen.toSet()), isEmpty);
      expect(quizId(order[3].q), seen.first);
    });
    test('AI topics', () {
      expect(aiTopicFor('vocab'), 'en_vocab');
      expect(aiTopicFor('gen-asean'), 'asean');
      expect(aiTopicFor('mixed'), 'mixed');
    });
  });

  group('Conference editing', () {
    test('types survive save and load, and seats can be trimmed', () {
      final t = conferenceTypes.first;
      final back = ConfType.fromStore(jsonDecode(jsonEncode(t.toStore())) as Map);
      expect(back.title, t.title);
      expect(back.scenarios.first.roles.map((r) => r.name), t.scenarios.first.roles.map((r) => r.name));
      expect(back.scenarios.first.roles.map((r) => r.female), t.scenarios.first.roles.map((r) => r.female));
      final sc = t.scenarios.first;
      final three = sc.withSeats(3, keep: sc.seats.last);
      expect(three.seats, hasLength(3));
      expect(three.seats, contains(sc.seats.last));
      expect(three.roles.where((r) => r.moderator), hasLength(1));
    });
    test('edited list keeps all four types', () {
      final d = AppData();
      final edited = ConfType('peace', 'My peace talks', 'x', Icons.abc, conferenceTypes[2].scenarios);
      d.drafts['conf.types'] = jsonEncode([edited.toStore()]);
      final list = conferenceList(d);
      expect(list, hasLength(4));
      expect(list[2].title, 'My peace talks');
      expect(list[0].title, 'Multilateral Negotiation');
    });
  });

  test('library type tags are removed from question text', () {
    expect(stripTypeTag("According to 'ASEAN (general)', what is the aim?"), "According to 'ASEAN', what is the aim?");
    expect(stripTypeTag('Under the Vienna Convention (1961), …'), 'Under the Vienna Convention (1961), …');
  });

  group('Word of the hour', () {
    test('each hour of a day brings a different word', () {
      final day = [for (var h = 0; h < 24; h++) wordForHour(DateTime(2026, 12, 24, h)).word];
      expect(day.toSet(), hasLength(24));
      expect(wordForHour(DateTime(2026, 12, 24, 9, 5)).word, wordForHour(DateTime(2026, 12, 24, 9, 55)).word);
    });
    test("today's words run from the first hour to now, newest first", () {
      final list = wordsToday(DateTime(2026, 12, 24, 10, 30), fromHour: 7);
      expect(list.map((e) => e.$1.hour), [10, 9, 8, 7]);
      expect(hourWords.every((w) => w.word.isNotEmpty && w.meaning.isNotEmpty), isTrue);
    });
    test('a long first sentence is cut at a comma for a faster start', () {
      const t = 'Well, thinking about what you said earlier, I really believe the plan could work if we start small and keep going. Good luck.';
      final parts = NaturalVoice.splitForSpeech(t);
      expect(parts.first.length, lessThan(70));
      expect(parts.join(' '), t);
    });
  });

  group('English Foundations', () {
    test('all 12 tenses and the listed structures have notes', () {
      expect(grammarNotes.where((n) => n.group == 'The 12 tenses'), hasLength(12));
      for (final id in ['parts_of_speech', 'sentence_structures', 'voice', 'reported_speech', 'conditionals', 'relative_clauses', 'articles_preps_conj']) {
        expect(grammarNotes.any((n) => n.id == id), isTrue, reason: id);
      }
      expect({for (final n in grammarNotes) n.id}, hasLength(grammarNotes.length));
    });
    test('expression questions have one correct answer', () {
      final qs = expressionQuestions(phrasalVerbs);
      expect(qs, hasLength(phrasalVerbs.length * 2));
      for (final q in qs) {
        expect((q['options'] as List).toSet(), hasLength(4));
        expect(q['answer'], inInclusiveRange(0, 3));
      }
      expect(writingGuides.map((g) => g.id), ['email', 'letter', 'report', 'minutes', 'diplomatic']);
    });
  });
}
