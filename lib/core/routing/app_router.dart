import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/app_controller.dart';
import '../../data/content/fluency_content.dart';
import '../../data/models.dart';
import '../../features/academies/academies_screen.dart';
import '../../features/admin/admin_screen.dart';
import '../../features/academies/chinese_academy_screen.dart';
import '../../features/academies/english_academy_screen.dart';
import '../../features/auth/sign_in_screen.dart';
import '../../features/chinese/characters_screen.dart';
import '../../features/chinese/course_screens.dart';
import '../../data/content/grammar_test.dart';
import '../../features/english/grammar_test_screen.dart';
import '../../features/ielts/ielts_exam_screen.dart';
import '../../features/english/pronunciation_screen.dart';
import '../../features/games/games_screens.dart';
import '../../features/games/learn_play.dart';
import '../../features/english/foundations_screens.dart';
import '../../features/diplomacy/conference_editor.dart';
import '../../features/diplomacy/conference_screen.dart';
import '../../features/library/library_screens.dart';
import '../../features/library/pdf_viewer_screen.dart';
import '../../features/chinese/pinyin_basics_screen.dart';
import '../../features/chinese/pinyin_trainer_screen.dart';
import '../../features/coach/chat_screen.dart';
import '../../features/coach/coach_screen.dart';
import '../../features/coach/roleplay_screen.dart';
import '../../features/coach/voice_coach_screen.dart';
import '../../features/diplomacy/diplomacy_hub.dart';
import '../../features/diplomacy/lab_and_writing.dart';
import '../../features/diplomacy/vocab_screens.dart';
import '../../features/fluency/fluency_session_screen.dart';
import '../../features/friend/friend_screen.dart';
import '../../features/fluency/fluency_setup_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/hsk/hsk_screen.dart';
import '../../features/ielts/ielts_dashboard_screen.dart';
import '../../features/ielts/mock_test_screen.dart';
import '../../features/ielts/speaking_screen.dart';
import '../../features/ielts/writing_screen.dart';
import '../../features/onboarding/choose_academy_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/practice/flashcards_screen.dart';
import '../../features/practice/practice_screen.dart';
import '../../features/profile/about_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/progress/progress_screen.dart';
import '../../features/shell/main_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final onboarded = ref.read(appProvider).data.profile.onboarded;
  Lang langOf(GoRouterState s) => s.pathParameters['lang'] == 'zh' ? Lang.zh : Lang.en;

  return GoRouter(
    initialLocation: onboarded ? '/home' : '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/choose', builder: (_, _) => const ChooseAcademyScreen()),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/academies', builder: (_, _) => const AcademiesScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/coach', builder: (_, _) => const CoachScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/progress', builder: (_, _) => const ProgressScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())]),
        ],
      ),
      GoRoute(path: '/english', builder: (_, _) => const EnglishAcademyScreen()),
      GoRoute(path: '/chinese', builder: (_, _) => const ChineseAcademyScreen()),
      GoRoute(path: '/ielts', builder: (_, _) => const IeltsDashboardScreen()),
      GoRoute(path: '/ielts/speaking', builder: (_, _) => const SpeakingScreen()),
      GoRoute(
        path: '/ielts/writing',
        builder: (_, s) => WritingScreen(initialMode: s.uri.queryParameters['mode']),
      ),
      GoRoute(path: '/ielts/mock', builder: (_, _) => const MockTestScreen()),
      GoRoute(path: '/practice/:kind', builder: (_, s) => PracticeScreen(kind: s.pathParameters['kind']!)),
      GoRoute(path: '/flashcards/:lang', builder: (_, s) => FlashcardsScreen(lang: langOf(s))),
      GoRoute(path: '/chinese/pinyin', builder: (_, _) => const PinyinTrainerScreen()),
      GoRoute(path: '/chinese/basics', builder: (_, _) => const PinyinBasicsScreen()),
      GoRoute(path: '/chinese/characters', builder: (_, s) => CharactersScreen(initial: s.uri.queryParameters['c'])),
      GoRoute(path: '/hsk', builder: (_, _) => const HskScreen()),
      GoRoute(path: '/fluency', builder: (_, s) => FluencySetupScreen(initialTopic: s.uri.queryParameters['topic'])),
      GoRoute(
        path: '/voice',
        builder: (_, s) => VoiceCoachScreen(config: s.extra is FluencyConfig ? s.extra! as FluencyConfig : const FluencyConfig(topicId: 'general')),
      ),
      GoRoute(path: '/chinese/course', builder: (_, _) => const ChineseCourseScreen()),
      GoRoute(path: '/chinese/lesson/:id', builder: (_, s) => CourseLessonScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/pronunciation', builder: (_, _) => const PronunciationScreen()),
      GoRoute(path: '/ielts/exam/:skill', builder: (_, s) => IeltsExamScreen(skill: s.pathParameters['skill'] == 'listening' ? 'listening' : 'reading')),
      GoRoute(path: '/grammar', builder: (_, _) => const GrammarTestScreen()),
      GoRoute(path: '/grammar/mistakes', builder: (_, _) => const GrammarDrillSetupScreen()),
      GoRoute(
        path: '/grammar/test',
        builder: (_, s) => GrammarTestScreen(questions: s.extra is List<GQ> ? s.extra! as List<GQ> : null, title: 'My Grammar Drill'),
      ),
      GoRoute(path: '/foundations', builder: (_, _) => const FoundationsHubScreen()),
      GoRoute(path: '/foundations/grammar', builder: (_, _) => const GrammarStructuresScreen()),
      GoRoute(path: '/foundations/grammar/:id', builder: (_, s) => GrammarNoteScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/foundations/phrasal', builder: (_, _) => const PhrasalIdiomsScreen()),
      GoRoute(path: '/foundations/sentences', builder: (_, _) => const SentenceBuilderScreen()),
      GoRoute(path: '/foundations/vocab', builder: (_, _) => const VocabMasterScreen()),
      GoRoute(path: '/foundations/writing', builder: (_, _) => const ProWritingScreen()),
      GoRoute(path: '/foundations/quiz', builder: (_, s) => FoundationQuizScreen(quiz: s.extra! as FoundationQuiz)),
      GoRoute(path: '/games', builder: (_, _) => const GamesScreen()),
      GoRoute(path: '/games/quiz', builder: (_, _) => const QuizTopicsScreen()),
      GoRoute(path: '/games/general', builder: (_, _) => const GeneralTopicsScreen()),
      GoRoute(path: '/games/hangman', builder: (_, _) => const HangmanTopicsScreen()),
      GoRoute(path: '/games/quiz/:mode', builder: (_, s) => QuizGameScreen(mode: s.pathParameters['mode']!)),
      GoRoute(path: '/games/hangman/:source', builder: (_, s) => HangmanScreen(source: s.pathParameters['source']!)),
      GoRoute(path: '/library', builder: (_, _) => const LibraryScreen()),
      GoRoute(
        path: '/library/:id/pdf',
        builder: (_, s) => LibraryPdfScreen(id: s.pathParameters['id']!, item: s.extra is Map<String, dynamic> ? s.extra! as Map<String, dynamic> : null),
      ),
      GoRoute(path: '/library/:id', builder: (_, s) => LibraryItemScreen(id: s.pathParameters['id']!)),
      GoRoute(path: '/friend', builder: (_, _) => const FriendScreen()),
      GoRoute(path: '/diplomacy', builder: (_, _) => const DiplomacyHubScreen()),
      GoRoute(path: '/diplomacy/vocab', builder: (_, s) => DipVocabScreen(cat: s.uri.queryParameters['cat'])),
      GoRoute(
        path: '/diplomacy/term',
        builder: (_, s) => TermScreen(term: s.uri.queryParameters['t'] ?? 'sovereignty', cat: s.uri.queryParameters['cat']),
      ),
      GoRoute(path: '/diplomacy/lab', builder: (_, _) => const ResearchLabScreen()),
      GoRoute(path: '/diplomacy/simulator', builder: (_, _) => const SimulatorScreen()),
      GoRoute(path: '/diplomacy/conference/edit', builder: (_, s) {
        final (id, i) = s.extra! as (String, int);
        return ConferenceEditScreen(typeId: id, scenario: i);
      }),
      GoRoute(path: '/diplomacy/conference', builder: (_, s) => ConferenceScreen(config: s.extra! as ConferenceConfig)),
      GoRoute(
        path: '/diplomacy/writing',
        builder: (_, s) => PolicyWritingScreen(kind: s.uri.queryParameters['kind'], prompt: s.uri.queryParameters['prompt']),
      ),
      GoRoute(path: '/diplomacy/plan', builder: (_, _) => const DipPlanScreen()),
      GoRoute(path: '/diplomacy/progress', builder: (_, _) => const DipProgressScreen()),
      GoRoute(
        path: '/fluency/session',
        builder: (_, s) => FluencySessionScreen(config: s.extra is FluencyConfig ? s.extra! as FluencyConfig : const FluencyConfig(topicId: 'general')),
      ),
      GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
      GoRoute(path: '/about', builder: (_, _) => const AboutScreen()),
      GoRoute(path: '/roleplay/:lang', builder: (_, s) => RoleplayScreen(lang: langOf(s))),
      GoRoute(
        path: '/chat/:lang',
        builder: (_, s) => ChatScreen(
          lang: langOf(s),
          scenarioIndex: int.tryParse(s.uri.queryParameters['scenario'] ?? '') ?? 0,
          sessionId: s.uri.queryParameters['session'],
        ),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(),
      body: Center(
        child: FilledButton(onPressed: () => context.go('/home'), child: const Text('Back to Home')),
      ),
    ),
  );
});
