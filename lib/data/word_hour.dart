import 'dart:math';

import 'content/diplomacy_content.dart';
import 'content/english_content.dart';

/// One English word for an hour of the day, with everything needed to learn it.
class HourWord {
  const HourWord(this.word, this.meaning, this.example, {this.km = '', this.pos = '', this.tag = ''});
  final String word, meaning, example, km, pos, tag;
}

/// IELTS words and diplomatic terms, in a fixed shuffled order so each hour
/// brings a different word and the whole list is covered before any repeats.
final List<HourWord> hourWords = () {
  final all = [
    for (final w in englishWords) HourWord(w.word, w.meaning, w.example, tag: 'IELTS vocabulary'),
    for (final t in dipTerms) HourWord(t.term, t.def, t.examples.isEmpty ? '' : t.examples.first, km: t.km, pos: t.pos, tag: 'Diplomatic English'),
  ];
  return all..shuffle(Random(2026));
}();

int _hourIndex(DateTime t) => DateTime.utc(t.year, t.month, t.day, t.hour).difference(DateTime.utc(2026)).inHours;

/// The word for the hour that [t] falls in (local time).
HourWord wordForHour(DateTime t) => hourWords[_hourIndex(t) % hourWords.length];

/// Today's words so far, one per hour from [fromHour], newest first.
List<(DateTime, HourWord)> wordsToday(DateTime now, {int fromHour = 6}) => [
      for (var h = now.hour; h >= min(fromHour, now.hour); h--)
        (DateTime(now.year, now.month, now.day, h), wordForHour(DateTime(now.year, now.month, now.day, h))),
    ];
