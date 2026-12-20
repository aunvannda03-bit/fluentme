import '../models.dart';

class DialogueLine {
  const DialogueLine(this.speaker, this.text, {this.pinyin, this.english});
  final String speaker;
  final String text;
  final String? pinyin;
  final String? english;

  static DialogueLine? fromAi(Object? j) {
    if (j is! Map || j['text'] is! String) return null;
    String? s(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
    return DialogueLine(s(j['speaker']) ?? 'A', (j['text'] as String).trim(),
        pinyin: s(j['pinyin']), english: s(j['english']));
  }
}

class Question {
  const Question(this.prompt, this.options, this.answer, this.explanation);
  final String prompt;
  final List<String> options;
  final int answer;
  final String explanation;

  static Question? fromAi(Object? j) {
    if (j is! Map) return null;
    final q = j['q'], opts = j['options'], a = j['answer'];
    if (q is! String || opts is! List || opts.length < 2 || a is! num) return null;
    final options = [for (final o in opts) '$o'];
    final answer = a.toInt();
    if (answer < 0 || answer >= options.length) return null;
    return Question(q, options, answer, '${j['explanation'] ?? ''}');
  }
}

/// A reading, listening or grammar practice set. Built-in sets are written
/// for FluentMe; generated sets come from the AI tutor and are labelled.
class PracticeSet {
  const PracticeSet({
    required this.lang,
    required this.skill,
    required this.title,
    this.passage,
    this.lines = const [],
    required this.questions,
    this.generated = false,
    this.sourceTitle,
    this.sourceUrl,
  });

  final Lang lang;
  final String skill;
  final String title;
  final String? passage;
  final List<DialogueLine> lines;
  final List<Question> questions;
  final bool generated;
  final String? sourceTitle;
  final String? sourceUrl;

  /// Validates and converts an AI response. Returns null if it is unusable.
  static PracticeSet? fromAi(Map<String, dynamic> j, Lang lang, String skill) {
    final qs = [for (final q in (j['questions'] as List? ?? const [])) ?Question.fromAi(q)];
    if (qs.length < 3) return null;
    final lines = [for (final l in (j['lines'] as List? ?? const [])) ?DialogueLine.fromAi(l)];
    final passage = j['passage'] is String ? (j['passage'] as String).trim() : null;
    if (skill == 'listening' && lines.isEmpty) return null;
    final src = j['source'];
    final url = src is Map && src['url'] is String && (src['url'] as String).startsWith('https://')
        ? src['url'] as String
        : null;
    return PracticeSet(
      lang: lang,
      skill: skill,
      title: j['title'] is String ? j['title'] as String : 'Practice set',
      passage: passage == null || passage.isEmpty ? null : passage,
      lines: lines,
      questions: qs,
      generated: true,
      sourceTitle: src is Map && src['title'] is String ? src['title'] as String : null,
      sourceUrl: url,
    );
  }
}

const tfng = ['TRUE', 'FALSE', 'NOT GIVEN'];
