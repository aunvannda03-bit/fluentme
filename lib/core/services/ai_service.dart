import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import 'account.dart';
import 'backend.dart';

/// Tasks the FluentMe AI backend understands. Prompts live on the server
/// (supabase/functions/ai-tutor), so the app cannot be used as an open proxy
/// and no AI keys are ever shipped in the APK.
enum AiTask {
  chatEnglish('chat_en'),
  chatChinese('chat_zh'),
  assessWriting('assess_writing'),
  assessSpeaking('assess_speaking'),
  generatePractice('generate_practice'),
  generateTask1('generate_task1'),
  example('example'),
  speakingQuestions('speaking_questions'),
  generateTask2('generate_task2'),
  topicVocab('topic_vocab'),
  pronunciationSentences('pronunciation_sentences'),
  defineWord('define_word'),
  sessionFeedback('session_feedback'),
  researchArticle('research_article'),
  assessBrief('assess_brief'),
  termPractice('term_practice'),
  friendChat('friend_chat'),
  pronunciationText('pronunciation_text'),
  pronunciationCheck('pronunciation_check'),
  ieltsReadingSection('ielts_reading_section'),
  ieltsListeningPart('ielts_listening_part'),
  grammarDrill('grammar_drill'),
  libraryQuiz('library_quiz'),
  generalQuiz('general_quiz'),
  generalHangman('general_hangman'),
  conferenceTurn('conference_turn'),
  foundationQuiz('foundation_quiz'),
  sentenceSet('sentence_set'),
  sentenceCheck('sentence_check'),
  vocabSet('vocab_set'),
  writingTask('writing_task'),
  writingReview('writing_review');

  const AiTask(this.id);
  final String id;

  /// Long generations (exam sections, articles) get more time.
  bool get slow => this == ieltsReadingSection || this == ieltsListeningPart || this == researchArticle || this == grammarDrill || this == libraryQuiz || this == generalQuiz || this == foundationQuiz || this == writingReview || this == vocabSet;
}

class AiException implements Exception {
  AiException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

/// Provider-independent interface. The default implementation calls a
/// Supabase Edge Function, which can use any AI provider.
abstract class AiService {
  bool get available;

  /// Why AI is unavailable, for display. Null when available.
  String? get unavailableReason;

  Future<Map<String, dynamic>> run(AiTask task, Map<String, dynamic> input,
      {bool Function(Map<String, dynamic>)? validate});
}

final aiServiceProvider = Provider<AiService>((ref) {
  if (!AppConfig.backendConfigured || !Backend.ready) return const UnconfiguredAiService();
  ref.watch(authUserProvider); // rebuild screens when the learner signs in or out
  return SupabaseAiService();
});

class UnconfiguredAiService implements AiService {
  const UnconfiguredAiService();
  @override
  bool get available => false;
  @override
  String get unavailableReason =>
      'AI features need the FluentMe server (Supabase). It is not set up in this build yet, so lessons that do not need AI still work.';
  @override
  Future<Map<String, dynamic>> run(AiTask task, Map<String, dynamic> input,
          {bool Function(Map<String, dynamic>)? validate}) =>
      throw AiException('not_configured', unavailableReason);
}

class SupabaseAiService implements AiService {
  SupabaseClient get _client => Supabase.instance.client;

  @override
  bool get available => _client.auth.currentSession != null;

  @override
  String? get unavailableReason =>
      available ? null : 'Sign in to use the AI teachers and AI feedback.';

  @override
  Future<Map<String, dynamic>> run(AiTask task, Map<String, dynamic> input,
      {bool Function(Map<String, dynamic>)? validate}) async {
    if (!available) throw AiException('unauthenticated', unavailableReason!);
    Object? lastError;
    // One automatic retry when the reply fails validation.
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        final res = await _client.functions
            .invoke('ai-tutor', body: {'task': task.id, 'input': input})
            .timeout(Duration(seconds: task.slow ? 150 : 90));
        final data = res.data;
        if (data is Map && data['result'] is Map) {
          final result = Map<String, dynamic>.from(data['result'] as Map);
          if (validate == null || validate(result)) return result;
          lastError = AiException('invalid', 'The AI reply came back in an unexpected format. Please try again.');
          continue;
        }
        throw AiException('invalid', 'The AI reply came back in an unexpected format. Please try again.');
      } on FunctionException catch (e) {
        throw _fromFunction(e);
      } on AiException catch (e) {
        lastError = e;
        if (e.code != 'invalid') rethrow;
      } catch (e) {
        throw AiException('network', 'Could not reach the AI service. Check your connection and try again.');
      }
    }
    throw lastError ?? AiException('invalid', 'The AI reply was not usable. Please try again.');
  }

  AiException _fromFunction(FunctionException e) {
    final details = e.details;
    final err = details is Map ? details['error'] : null;
    final code = err is Map ? '${err['code']}' : 'error_${e.status}';
    final msg = err is Map && err['message'] is String
        ? err['message'] as String
        : switch (e.status) {
            401 => 'Please sign in again.',
            429 => "You've reached today's AI limit. Lessons without AI are still available.",
            503 => 'The AI service is not configured on the server yet.',
            _ => 'The AI service had a problem. Please try again.',
          };
    return AiException(code, msg);
  }
}
