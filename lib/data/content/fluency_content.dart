import 'package:material_ui/material_ui.dart';

/// English Fluency topics. The AI teacher's role for each topic is defined on
/// the server (supabase/functions/ai-tutor/prompts.ts) by the same id.
class FluencyTopic {
  const FluencyTopic(this.id, this.title, this.blurb, this.category, this.icon, this.color, this.role, this.sentences, {this.route, this.short});
  final String id;
  final String title;

  /// One-line English description.
  final String blurb;

  /// Filter group: everyday, career, ielts or diplomacy.
  final String category;

  /// Opens this screen instead of an AI session (IELTS skill shortcuts).
  final String? route;

  /// Shorter title for grid tiles.
  final String? short;
  final IconData icon;
  final Color color;

  /// Who the AI plays in role-play mode (shown to the learner).
  final String role;

  /// Built-in sentences for pronunciation practice (work offline).
  final List<String> sentences;
}

const fluencyTopics = [
  FluencyTopic('general', 'General English (All Topics)', 'Mixed everyday topics with a friendly tutor', 'everyday', Icons.public_rounded, Color(0xFF1E6FF2), 'A friendly English tutor', [
    'I usually spend my weekends catching up with friends and family.',
    'Could you tell me a little more about where you grew up?',
    "To be honest, I've never really thought about it before.",
    'It depends on the situation, but I generally prefer to plan ahead.',
  ]),
  FluencyTopic('diplomatic', 'Diplomatic English', 'Diplomatic English Coach: official meetings, tact and formal register', 'diplomacy', Icons.account_balance_rounded, Color(0xFF0E2A5E), 'A senior diplomat at an official meeting', [
    'On behalf of my government, I would like to thank you for your warm welcome.',
    'We share your concerns and remain committed to finding a peaceful solution.',
    'With respect, our position on this matter has not changed.',
    'I propose that our teams continue these discussions at a technical level.',
  ]),
  FluencyTopic('interview', 'Job Interview', 'Answer interview questions and present yourself well', 'career', Icons.work_rounded, Color(0xFF7B4FE0), 'A hiring manager interviewing you', [
    'I believe my experience in project management makes me a strong candidate.',
    'One of my greatest strengths is my ability to work well under pressure.',
    'In my previous role, I was responsible for training new members of staff.',
    'Could you tell me more about the opportunities for professional development?',
  ]),
  FluencyTopic('daily', 'Daily Life', 'Everyday conversation, small talk and social situations', 'everyday', Icons.wb_sunny_rounded, Color(0xFFF2A516), 'A friendly neighbour', [
    'Would you mind if I borrowed your umbrella for a moment?',
    "I'm going to the supermarket later. Do you need anything?",
    "It was lovely to see you again. Let's keep in touch.",
    "Sorry I'm late. The traffic was absolutely terrible this morning.",
  ]),
  FluencyTopic('travel', 'Tourism & Travel', 'Airports, hotels, restaurants and getting around', 'everyday', Icons.flight_takeoff_rounded, Color(0xFF0FA3B1), 'Airport, hotel and restaurant staff', [
    'I have a reservation under the name Vannda for three nights.',
    'Excuse me, could you tell me how to get to the city centre?',
    'Could I have a window seat, please, if one is available?',
    'We would like a table for two by the window, please.',
  ]),
  FluencyTopic('business', 'Business English', 'Meetings, emails, presentations and clients', 'career', Icons.business_center_rounded, Color(0xFF1F9D57), 'A business colleague or client', [
    "Let's move on to the next item on the agenda.",
    "I'm writing to follow up on our meeting last Thursday.",
    'Could we schedule a call to discuss the proposal in more detail?',
    'Our sales have increased steadily over the last two quarters.',
  ]),
  FluencyTopic('negotiation', 'Negotiation & Persuasion', 'Negotiate, persuade and resolve disagreements', 'career', Icons.handshake_rounded, Color(0xFFE0442B), 'Your negotiation counterpart', [
    'I understand your position, but we need a little more flexibility on price.',
    'If you can agree to a longer contract, we can offer a better rate.',
    "Let's look for a solution that works for both sides.",
    "That's a reasonable offer, and I'm prepared to consider it.",
  ]),
  FluencyTopic('academic', 'Academic English', 'Seminars, study skills and university life', 'ielts', Icons.school_rounded, Color(0xFF8E5BE8), 'A university tutor', [
    'The evidence suggests that there is a strong link between sleep and memory.',
    'In my essay, I will compare two different approaches to this problem.',
    'Could you recommend some further reading on this subject?',
    'This study has several limitations that should be taken into account.',
  ]),
  FluencyTopic('presentation', 'Presentation & Public Speaking', 'Structure talks and speak with confidence', 'career', Icons.co_present_rounded, Color(0xFFD9480F), 'A public-speaking coach and audience', [
    'Good morning, everyone, and thank you for being here today.',
    'I have divided my presentation into three main parts.',
    'As you can see from this chart, the numbers rose sharply last year.',
    'To sum up, I would like to highlight three key points.',
  ]),
  FluencyTopic('social', 'Social & Networking', 'Meet new people and build your network', 'everyday', Icons.people_alt_rounded, Color(0xFF2F80ED), 'A new contact at a networking event', [
    "Hi, I don't think we've met before. I'm Vannda.",
    'So, what brings you to this event today?',
    "It's been great talking to you. Shall we connect online?",
    'I work in education, mainly with language learners.',
  ]),
  FluencyTopic('news', 'News & Current Affairs', 'Discuss global issues fairly, with reasons', 'diplomacy', Icons.newspaper_rounded, Color(0xFF5A6680), 'A balanced discussion partner', [
    'According to recent reports, prices have risen across the region.',
    'There are strong arguments on both sides of this debate.',
    'I think the government should invest more in public transport.',
    'It will be interesting to see how this situation develops.',
  ]),
  FluencyTopic('leadership', 'Leadership & Management', 'Lead teams, delegate and give feedback', 'career', Icons.military_tech_rounded, Color(0xFFB7791F), 'A member of your team', [
    'I really appreciate the effort you put into this project.',
    "Let's set clear goals for the next three months.",
    'Could you take the lead on organising the training session?',
    "I'd like to give you some feedback on yesterday's meeting.",
  ]),
  FluencyTopic('debate', 'Debate & Critical Thinking', 'Argue a position, rebut and reason logically', 'career', Icons.forum_rounded, Color(0xFF6A42D8), 'A debate opponent arguing the other side', [
    "I'd argue that the benefits clearly outweigh the risks.",
    "That's an interesting point, but I'm not entirely convinced.",
    'What evidence do you have to support that claim?',
    'On the other hand, we must also consider the long-term costs.',
  ]),
  // ---- IELTS Academic
  FluencyTopic('ielts', 'IELTS Speaking (Band 7.5)', 'IELTS Academic Examiner: Parts 1-3 with band-focused feedback', 'ielts', Icons.record_voice_over_rounded, Color(0xFFD93A3A), 'An IELTS speaking examiner', [
    "I'd say that public transport has improved considerably in recent years.",
    "On the one hand, technology saves time; on the other, it can be quite isolating.",
    "If I'm honest, I've always been fascinated by how cities develop.",
    "It's a difficult question, but I'd probably choose to study abroad.",
  ], short: 'IELTS Speaking\n(Band 7.5)'),
  FluencyTopic('ielts_listening', 'IELTS Listening', 'British conversations and lectures with questions', 'ielts', Icons.headphones_rounded, Color(0xFF2F80ED), '', [], route: '/practice/en-listening'),
  FluencyTopic('ielts_reading', 'IELTS Reading', 'Academic passages with exam-style questions', 'ielts', Icons.menu_book_rounded, Color(0xFF8E5BE8), '', [], route: '/practice/en-reading'),
  FluencyTopic('ielts_writing', 'IELTS Writing', 'Task 1 and Task 2 with criterion feedback', 'ielts', Icons.edit_note_rounded, Color(0xFF7B4FE0), '', [], route: '/ielts/writing'),
  // ---- Diplomacy & international affairs (AI teacher roles)
  FluencyTopic('un', 'UN Terminology & International Organisations', 'UN Terminology Tutor: UN bodies, procedure and resolution language', 'diplomacy', Icons.public_rounded, Color(0xFF2F80ED), 'A delegate in a UN committee meeting', [
    "The delegation of Cambodia would like to thank the Chair for convening this meeting.",
    "We support the draft resolution and wish to be added as a co-sponsor.",
    "My delegation abstained in the vote for the reasons stated earlier.",
    "We call on all Member States to implement the resolution in full.",
  ], short: 'UN & International\nOrganisations'),
  FluencyTopic('geopolitics', 'Geopolitics & International Affairs', 'Geopolitics Research Tutor: actors, interests and competing viewpoints', 'diplomacy', Icons.travel_explore_rounded, Color(0xFF0FA3B1), 'A geopolitics research tutor', [
    "Regional stability depends on a careful balance of competing interests.",
    "Analysts disagree about whether sanctions achieve their stated aims.",
    "Smaller states often pursue a strategy of hedging between larger powers.",
    "The evidence suggests that economic ties can reduce the risk of conflict.",
  ], short: 'Geopolitics &\nInternational Affairs'),
  FluencyTopic('trade', 'International Trade & Economic Diplomacy', 'International Trade Expert Tutor: tariffs, agreements and WTO rules', 'diplomacy', Icons.directions_boat_rounded, Color(0xFF1F9D57), 'A trade negotiator from a partner country', [
    "We are seeking a phased reduction of tariffs over five years.",
    "Rules of origin will be one of the most difficult chapters to agree.",
    "Non-tariff barriers remain a serious concern for our exporters.",
    "Both sides have an interest in resilient and diversified supply chains.",
  ], short: 'International\nTrade & Business'),
  FluencyTopic('dip_negotiation', 'Diplomatic Negotiation', 'Diplomatic Negotiation Partner: firm, courteous and strategic', 'diplomacy', Icons.handshake_rounded, Color(0xFFE0442B), 'Your counterpart in a diplomatic negotiation', [
    "We appreciate your proposal, but we have some reservations about the timeline.",
    "Perhaps we could explore language that addresses both of our concerns.",
    "My government would be prepared to show flexibility on this point.",
    "Let us take this back to our capitals and reconvene next week.",
  ], short: 'Diplomatic\nNegotiation'),
  FluencyTopic('policy', 'Diplomatic Writing & Policy Briefs', 'Policy Writing Coach: structure, clarity and recommendations', 'diplomacy', Icons.description_rounded, Color(0xFFB7791F), 'A policy writing coach', [
    "This brief sets out three options for the Ministry's consideration.",
    "On balance, the evidence supports a gradual approach.",
    "We recommend that the government prioritise regional cooperation.",
    "Implementation will require close coordination between ministries.",
  ], short: 'Policy Writing\nCoach'),
];

FluencyTopic topicById(String id) => fluencyTopics.firstWhere((t) => t.id == id, orElse: () => fluencyTopics.first);

/// Topics the AI teacher can run (not the IELTS shortcut tiles).
List<FluencyTopic> get aiTopics => [for (final t in fluencyTopics) if (t.route == null) t];

const fluencyFilters = [('all', 'All'), ('ielts', 'IELTS'), ('diplomacy', 'Diplomacy'), ('career', 'Career'), ('everyday', 'Everyday')];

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
    this.scenario,
  });
  final String topicId;
  final String level;
  final FluencyMode mode;
  final String teacher;
  final String accent;
  final int minutes;

  /// Role-play brief from the negotiation simulator or research lab.
  final String? scenario;

  FluencyTopic get topic => topicById(topicId);

  Map<String, dynamic> toJson() => {'topic_id': topicId, 'level': level, 'mode': mode.name, 'teacher': teacher, 'accent': accent, 'minutes': minutes, 'scenario': ?scenario};

  static FluencyConfig? fromJson(Object? j) {
    if (j is! Map || j['topic_id'] is! String) return null;
    return FluencyConfig(
      topicId: j['topic_id'] as String,
      level: '${j['level'] ?? 'intermediate'}',
      mode: FluencyMode.values.firstWhere((m) => m.name == j['mode'], orElse: () => FluencyMode.conversation),
      teacher: '${j['teacher'] ?? 'friendly'}',
      accent: j['accent'] == 'en-US' ? 'en-US' : 'en-GB',
      minutes: (j['minutes'] as num?)?.toInt() ?? 10,
      scenario: j['scenario'] is String ? j['scenario'] as String : null,
    );
  }

  FluencyConfig copyWith({String? topicId, String? level, FluencyMode? mode, String? teacher, String? accent, int? minutes, String? scenario}) => FluencyConfig(
        topicId: topicId ?? this.topicId,
        level: level ?? this.level,
        mode: mode ?? this.mode,
        teacher: teacher ?? this.teacher,
        accent: accent ?? this.accent,
        minutes: minutes ?? this.minutes,
        scenario: scenario ?? this.scenario,
      );
}
