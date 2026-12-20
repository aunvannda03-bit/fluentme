import 'package:material_ui/material_ui.dart';

/// English Fluency topics. The AI teacher's role for each topic is defined on
/// the server (supabase/functions/ai-tutor/prompts.ts) by the same id.
class FluencyTopic {
  const FluencyTopic(this.id, this.title, this.khmer, this.icon, this.color, this.role, this.sentences);
  final String id;
  final String title;
  final String khmer;
  final IconData icon;
  final Color color;

  /// Who the AI plays in role-play mode (shown to the learner).
  final String role;

  /// Built-in sentences for pronunciation practice (work offline).
  final List<String> sentences;
}

const fluencyTopics = [
  FluencyTopic('general', 'General English (All Topics)', 'ហាត់អង់គ្លេសទូទៅ និងចម្រុះប្រធានបទ', Icons.public_rounded, Color(0xFF1E6FF2), 'A friendly English tutor', [
    'I usually spend my weekends catching up with friends and family.',
    'Could you tell me a little more about where you grew up?',
    "To be honest, I've never really thought about it before.",
    'It depends on the situation, but I generally prefer to plan ahead.',
  ]),
  FluencyTopic('diplomatic', 'Diplomatic English', 'ការទូត កិច្ចប្រជុំផ្លូវការ និងការទំនាក់ទំនងអន្តរជាតិ', Icons.account_balance_rounded, Color(0xFF0E2A5E), 'A senior diplomat at an official meeting', [
    'On behalf of my government, I would like to thank you for your warm welcome.',
    'We share your concerns and remain committed to finding a peaceful solution.',
    'With respect, our position on this matter has not changed.',
    'I propose that our teams continue these discussions at a technical level.',
  ]),
  FluencyTopic('interview', 'Job Interview', 'សម្ភាសន៍ការងារ ឆ្លើយសំណួរ និងបង្ហាញខ្លួន', Icons.work_rounded, Color(0xFF7B4FE0), 'A hiring manager interviewing you', [
    'I believe my experience in project management makes me a strong candidate.',
    'One of my greatest strengths is my ability to work well under pressure.',
    'In my previous role, I was responsible for training new members of staff.',
    'Could you tell me more about the opportunities for professional development?',
  ]),
  FluencyTopic('daily', 'Daily Life', 'ការសន្ទនាប្រចាំថ្ងៃ ការសួរឆ្លើយ និងទំនាក់ទំនងសង្គម', Icons.wb_sunny_rounded, Color(0xFFF2A516), 'A friendly neighbour', [
    'Would you mind if I borrowed your umbrella for a moment?',
    "I'm going to the supermarket later. Do you need anything?",
    "It was lovely to see you again. Let's keep in touch.",
    "Sorry I'm late. The traffic was absolutely terrible this morning.",
  ]),
  FluencyTopic('travel', 'Tourism & Travel', 'ព្រលានយន្តហោះ សណ្ឋាគារ ភោជនីយដ្ឋាន និងការធ្វើដំណើរ', Icons.flight_takeoff_rounded, Color(0xFF0FA3B1), 'Airport, hotel and restaurant staff', [
    'I have a reservation under the name Vannda for three nights.',
    'Excuse me, could you tell me how to get to the city centre?',
    'Could I have a window seat, please, if one is available?',
    'We would like a table for two by the window, please.',
  ]),
  FluencyTopic('business', 'Business English', 'ការប្រជុំ អ៊ីមែល ការធ្វើបទបង្ហាញ និងការទំនាក់ទំនងពាណិជ្ជកម្ម', Icons.business_center_rounded, Color(0xFF1F9D57), 'A business colleague or client', [
    "Let's move on to the next item on the agenda.",
    "I'm writing to follow up on our meeting last Thursday.",
    'Could we schedule a call to discuss the proposal in more detail?',
    'Our sales have increased steadily over the last two quarters.',
  ]),
  FluencyTopic('negotiation', 'Negotiation & Persuasion', 'ការចរចា ការបញ្ចុះបញ្ចូល និងការដោះស្រាយភាពខ្វែងគំនិត', Icons.handshake_rounded, Color(0xFFE0442B), 'Your negotiation counterpart', [
    'I understand your position, but we need a little more flexibility on price.',
    'If you can agree to a longer contract, we can offer a better rate.',
    "Let's look for a solution that works for both sides.",
    "That's a reasonable offer, and I'm prepared to consider it.",
  ]),
  FluencyTopic('academic', 'Academic English', 'ភាសាអង់គ្លេសសម្រាប់ការសិក្សា និងសាកលវិទ្យាល័យ', Icons.school_rounded, Color(0xFF8E5BE8), 'A university tutor', [
    'The evidence suggests that there is a strong link between sleep and memory.',
    'In my essay, I will compare two different approaches to this problem.',
    'Could you recommend some further reading on this subject?',
    'This study has several limitations that should be taken into account.',
  ]),
  FluencyTopic('presentation', 'Presentation & Public Speaking', 'ការធ្វើបទបង្ហាញ និងនិយាយជាសាធារណៈ', Icons.co_present_rounded, Color(0xFFD9480F), 'A public-speaking coach and audience', [
    'Good morning, everyone, and thank you for being here today.',
    'I have divided my presentation into three main parts.',
    'As you can see from this chart, the numbers rose sharply last year.',
    'To sum up, I would like to highlight three key points.',
  ]),
  FluencyTopic('social', 'Social & Networking', 'ការស្គាល់មនុស្សថ្មី ការសន្ទនាក្នុងកម្មវិធី និងបង្កើតទំនាក់ទំនង', Icons.people_alt_rounded, Color(0xFF2F80ED), 'A new contact at a networking event', [
    "Hi, I don't think we've met before. I'm Vannda.",
    'So, what brings you to this event today?',
    "It's been great talking to you. Shall we connect online?",
    'I work in education, mainly with language learners.',
  ]),
  FluencyTopic('news', 'News & Current Affairs', 'ពិភាក្សាព័ត៌មាន និងបញ្ហាសង្គមសកល', Icons.newspaper_rounded, Color(0xFF5A6680), 'A balanced discussion partner', [
    'According to recent reports, prices have risen across the region.',
    'There are strong arguments on both sides of this debate.',
    'I think the government should invest more in public transport.',
    'It will be interesting to see how this situation develops.',
  ]),
  FluencyTopic('leadership', 'Leadership & Management', 'ការដឹកនាំ ការគ្រប់គ្រងក្រុម និងការផ្តល់មតិយោបល់', Icons.military_tech_rounded, Color(0xFFB7791F), 'A member of your team', [
    'I really appreciate the effort you put into this project.',
    "Let's set clear goals for the next three months.",
    'Could you take the lead on organising the training session?',
    "I'd like to give you some feedback on yesterday's meeting.",
  ]),
  FluencyTopic('debate', 'Debate & Critical Thinking', 'ការជជែកពិភាក្សា ការបញ្ចេញមតិ និងការប្រើហេតុផល', Icons.forum_rounded, Color(0xFF6A42D8), 'A debate opponent arguing the other side', [
    "I'd argue that the benefits clearly outweigh the risks.",
    "That's an interesting point, but I'm not entirely convinced.",
    'What evidence do you have to support that claim?',
    'On the other hand, we must also consider the long-term costs.',
  ]),
];

FluencyTopic topicById(String id) => fluencyTopics.firstWhere((t) => t.id == id, orElse: () => fluencyTopics.first);

enum FluencyMode { conversation, roleplay, vocabulary, listening, pronunciation }

extension FluencyModeX on FluencyMode {
  String get label => switch (this) {
        FluencyMode.conversation => 'AI Conversation',
        FluencyMode.roleplay => 'Role-play',
        FluencyMode.vocabulary => 'Vocabulary',
        FluencyMode.listening => 'Listening',
        FluencyMode.pronunciation => 'Pronunciation',
      };
  IconData get icon => switch (this) {
        FluencyMode.conversation => Icons.chat_rounded,
        FluencyMode.roleplay => Icons.theater_comedy_rounded,
        FluencyMode.vocabulary => Icons.style_rounded,
        FluencyMode.listening => Icons.headphones_rounded,
        FluencyMode.pronunciation => Icons.record_voice_over_rounded,
      };
}

/// Choices made on the English Fluency setup screen.
class FluencyConfig {
  const FluencyConfig({
    required this.topicId,
    this.level = 'intermediate',
    this.mode = FluencyMode.conversation,
    this.teacher = 'friendly',
    this.accent = 'en-GB',
    this.minutes = 10,
  });
  final String topicId;
  final String level;
  final FluencyMode mode;
  final String teacher;
  final String accent;
  final int minutes;

  FluencyTopic get topic => topicById(topicId);

  Map<String, dynamic> toJson() => {'topic_id': topicId, 'level': level, 'mode': mode.name, 'teacher': teacher, 'accent': accent, 'minutes': minutes};

  static FluencyConfig? fromJson(Object? j) {
    if (j is! Map || j['topic_id'] is! String) return null;
    return FluencyConfig(
      topicId: j['topic_id'] as String,
      level: '${j['level'] ?? 'intermediate'}',
      mode: FluencyMode.values.firstWhere((m) => m.name == j['mode'], orElse: () => FluencyMode.conversation),
      teacher: '${j['teacher'] ?? 'friendly'}',
      accent: j['accent'] == 'en-US' ? 'en-US' : 'en-GB',
      minutes: (j['minutes'] as num?)?.toInt() ?? 10,
    );
  }

  FluencyConfig copyWith({String? topicId, String? level, FluencyMode? mode, String? teacher, String? accent, int? minutes}) => FluencyConfig(
        topicId: topicId ?? this.topicId,
        level: level ?? this.level,
        mode: mode ?? this.mode,
        teacher: teacher ?? this.teacher,
        accent: accent ?? this.accent,
        minutes: minutes ?? this.minutes,
      );
}
