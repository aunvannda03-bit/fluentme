// Original practice content written for FluentMe. None of it is taken from
// official IELTS papers.
import '../models.dart';
import 'practice.dart';

class WordCard {
  const WordCard(this.word, this.meaning, this.example, {this.pinyin});
  final String word;
  final String meaning;
  final String example;
  final String? pinyin;
}

const englishWords = [
  WordCard('mitigate', 'to make something harmful less severe', 'Planting trees can help mitigate heat in cities.'),
  WordCard('substantial', 'large in size, value or importance', 'There has been a substantial rise in remote working.'),
  WordCard('allocate', 'to give a resource to a particular purpose', 'The council allocated more funding to public transport.'),
  WordCard('ambiguous', 'having more than one possible meaning', 'The wording of the question was ambiguous.'),
  WordCard('coherent', 'logical and well organised', 'She gave a clear and coherent argument.'),
  WordCard('comprehensive', 'including everything or nearly everything', 'The report offers a comprehensive review of the evidence.'),
  WordCard('constrain', 'to limit or restrict', 'Growth was constrained by a shortage of workers.'),
  WordCard('deteriorate', 'to become worse', 'Air quality deteriorated during the heatwave.'),
  WordCard('diminish', 'to become or make smaller or less', 'The effect diminished over time.'),
  WordCard('discrepancy', 'a difference between things that should match', 'There is a discrepancy between the two sets of figures.'),
  WordCard('enhance', 'to improve the quality or value of', 'Good lighting can enhance a room.'),
  WordCard('fluctuate', 'to rise and fall irregularly', 'Prices fluctuated throughout the year.'),
  WordCard('hypothesis', 'an idea that is tested by research', "The data supported the researchers' hypothesis."),
  WordCard('implement', 'to put a plan or decision into effect', 'The school implemented a new timetable.'),
  WordCard('inevitable', 'certain to happen', 'Some disruption is inevitable during building work.'),
  WordCard('infrastructure', 'basic systems such as roads, power and water', 'The region needs investment in infrastructure.'),
  WordCard('justify', 'to show that something is reasonable', 'Can the cost be justified?'),
  WordCard('notion', 'an idea or belief', 'The notion of a job for life is fading.'),
  WordCard('perceive', 'to notice or understand something in a particular way', 'Older adults may perceive risk differently.'),
  WordCard('predominantly', 'mainly; mostly', 'The audience was predominantly young.'),
  WordCard('prioritise', 'to treat something as more important', 'Governments should prioritise early education.'),
  WordCard('profound', 'very great or intense', 'The internet has had a profound impact on learning.'),
  WordCard('sustainable', 'able to continue without harming the environment', 'We need more sustainable forms of farming.'),
  WordCard('undermine', 'to weaken gradually', 'Misinformation can undermine public trust.'),
  WordCard('viable', 'able to work successfully', 'Is the plan financially viable?'),
  WordCard('widespread', 'existing in many places or among many people', 'There is widespread support for the policy.'),
  WordCard('consequently', 'as a result', 'Costs rose; consequently, prices increased.'),
  WordCard('nevertheless', 'despite what has just been said', 'The task was difficult; nevertheless, they finished on time.'),
  WordCard('advocate', 'to publicly support an idea', 'Many doctors advocate regular exercise.'),
  WordCard('contemporary', 'belonging to the present time', 'The gallery shows contemporary art.'),
];

const speakingPart1 = [
  'Where is your hometown, and what do you like most about it?',
  'Do you work or are you a student? Tell me about it.',
  'How do you usually spend your weekends?',
  'Do you prefer reading books or watching films? Why?',
  'What kind of weather do you like best?',
  'How often do you use your mobile phone, and what for?',
  'Do you enjoy cooking? Why or why not?',
  'What did you enjoy doing as a child?',
  'Do you prefer mornings or evenings? Why?',
  'What kind of music do you listen to?',
  'How do you usually travel to work or school?',
  'Do you like spending time outdoors?',
  'What is your favourite season of the year?',
  'Do you prefer shopping online or in shops?',
  'How often do you meet your friends?',
  'Is there a sport you enjoy watching or playing?',
  'What do you usually have for breakfast?',
  'Do you like taking photographs?',
  'How do you relax after a busy day?',
  'Have you ever learned to play a musical instrument?',
  'Do you prefer living in a house or a flat?',
  'What kind of films do you enjoy?',
  'Do you often go to museums or galleries?',
  'How important is your mobile phone to you?',
];

class CueCard {
  const CueCard(this.topic, this.points);
  final String topic;
  final List<String> points;
}

const speakingPart2 = [
  CueCard('Describe a skill you would like to learn.',
      ['what the skill is', 'why you want to learn it', 'how you would learn it', 'and explain how it would help you in the future']),
  CueCard('Describe a place you visited that left a strong impression on you.',
      ['where it was', 'when you went there', 'what you did there', 'and explain why it impressed you']),
  CueCard('Describe a person who has helped you achieve a goal.',
      ['who the person is', 'what the goal was', 'how they helped you', 'and explain how you felt about their help']),
  CueCard('Describe a piece of technology you find useful.',
      ['what it is', 'when you started using it', 'what you use it for', 'and explain why it is useful to you']),
  CueCard('Describe a book you enjoyed reading.',
      ['what the book was', 'when you read it', 'what it was about', 'and explain why you enjoyed it']),
  CueCard('Describe a time you helped someone.',
      ['who you helped', 'what the situation was', 'how you helped them', 'and explain how you felt afterwards']),
  CueCard('Describe a festival or celebration in your country.',
      ['what it is', 'when it takes place', 'what people do', 'and explain why it is important to people']),
  CueCard('Describe a journey you remember well.',
      ['where you went', 'how you travelled', 'who you were with', 'and explain why you remember it']),
  CueCard('Describe a goal you would like to achieve in the next five years.',
      ['what the goal is', 'why you chose it', 'what you need to do to achieve it', 'and explain how you would feel if you achieved it']),
  CueCard('Describe a time you had to make a difficult decision.',
      ['what the decision was', 'when you had to make it', 'what you decided', 'and explain why it was difficult']),
  CueCard('Describe a building you find interesting.',
      ['where it is', 'what it looks like', 'what it is used for', 'and explain why you find it interesting']),
  CueCard('Describe a teacher who influenced you.',
      ['who the teacher was', 'what subject they taught', 'what they were like', 'and explain how they influenced you']),
];

const speakingPart3 = [
  'Why do you think some people find it hard to learn new skills as adults?',
  'How has tourism changed the places people visit in your country?',
  'Should governments invest more in public transport or in roads? Why?',
  'Do you think technology has made people more or less sociable?',
  'What qualities make someone a good teacher?',
  'How might working life change over the next twenty years?',
  'Why do some people prefer to read e-books rather than printed books?',
  'Should children be required to help with housework?',
  'How do traditional festivals change over time?',
  'Is it better to travel alone or with others?',
  'What are the advantages of setting long-term goals?',
  'Why do some people find it hard to make decisions?',
  'How does architecture affect the way people feel?',
  'Should teachers be paid more? Why or why not?',
  'Has online learning made education fairer?',
  'Why do some cities attract more tourists than others?',
  'How can people be encouraged to help their community?',
  'What makes a public building successful?',
];

class WritingTask {
  const WritingTask(this.type, this.prompt, {this.chart, this.sample = false});
  final String type;
  final String prompt;
  final ChartData? chart;
  final bool sample;
}

class ChartData {
  const ChartData(this.title, this.unit, this.labels, this.series);
  final String title;
  final String unit;
  final List<String> labels;
  final List<(String, List<double>)> series;

  static ChartData? fromAi(Object? j) {
    if (j is! Map || j['labels'] is! List || j['series'] is! List) return null;
    final labels = [for (final l in j['labels'] as List) '$l'];
    if (labels.length < 2 || labels.length > 8) return null;
    final series = <(String, List<double>)>[];
    for (final s in j['series'] as List) {
      if (s is! Map || s['values'] is! List) return null;
      final values = [for (final v in s['values'] as List) if (v is num) v.toDouble()];
      if (values.length != labels.length) return null;
      series.add(('${s['name'] ?? ''}', values));
    }
    if (series.isEmpty || series.length > 5) return null;
    return ChartData('${j['title'] ?? ''}', '${j['unit'] ?? ''}', labels, series);
  }
}

const task1Sample = WritingTask(
  'Bar chart',
  'The chart below shows the percentage of households in three towns that recycled their waste in 2010, 2015 and 2020. '
      'Summarise the information by selecting and reporting the main features, and make comparisons where relevant.',
  chart: ChartData('Households that recycle (%)', '%', ['2010', '2015', '2020'], [
    ('Ashford', [32, 45, 61]),
    ('Brightwell', [48, 52, 55]),
    ('Calder', [20, 38, 64]),
  ]),
  sample: true,
);

const task2Prompts = [
  WritingTask('Opinion', 'Some people believe that university education should be free for all students. To what extent do you agree or disagree?'),
  WritingTask('Discussion', 'Some people think that children should start school at a very early age, while others believe they should begin later. Discuss both views and give your own opinion.'),
  WritingTask('Advantages and disadvantages', 'More and more people are choosing to work from home. Do the advantages of this trend outweigh the disadvantages?'),
  WritingTask('Problem and solution', 'In many cities, traffic congestion is getting worse. What are the causes of this problem, and what measures could be taken to solve it?'),
  WritingTask('Two-part question', 'Many people now get their news from social media rather than newspapers or television. Why is this happening? Is this a positive or negative development?'),
  WritingTask('Opinion', 'Some people think that all young people should be required to do unpaid community work in their free time. To what extent do you agree or disagree?'),
  WritingTask('Discussion', 'Some people believe that governments should spend money on space exploration, while others think the money should be used to solve problems on Earth. Discuss both views and give your own opinion.'),
  WritingTask('Advantages and disadvantages', 'In many countries, people are living longer than ever before. What are the advantages and disadvantages of this trend?'),
  WritingTask('Problem and solution', 'Many young people today spend too much time on electronic devices. What problems does this cause, and what can be done to address them?'),
  WritingTask('Two-part question', 'More people are choosing to live alone than in the past. Why is this happening? What effects does this have on society?'),
  WritingTask('Opinion', 'Museums and art galleries should be free for everyone. To what extent do you agree or disagree?'),
  WritingTask('Discussion', 'Some people think that the best way to reduce crime is to give longer prison sentences. Others believe there are better ways. Discuss both views and give your opinion.'),
  WritingTask('Advantages and disadvantages', 'Many companies now allow employees to choose their own working hours. Do the advantages of this outweigh the disadvantages?'),
  WritingTask('Problem and solution', 'In many cities, housing has become too expensive for young people. What are the causes, and what solutions can you suggest?'),
  WritingTask('Two-part question', 'International tourism has grown rapidly in recent decades. What are the reasons for this? Is it a positive or negative development for local communities?'),
];

const englishReadingSets = [
  PracticeSet(
    lang: Lang.en,
    skill: 'reading',
    title: 'Farming on the rooftops',
    passage: '''In many crowded cities, flat roofs are being transformed into productive gardens. Supporters of rooftop farming argue that growing vegetables close to where people live reduces the distance food must travel, which in turn lowers transport costs and emissions. A rooftop garden in a city centre can also absorb rainwater that would otherwise flood drains during heavy storms.

However, the practice is not without difficulties. Not every building can support the weight of wet soil, and strengthening an older roof can be expensive. Water must often be pumped upwards, and strong winds at height can damage young plants. For these reasons, many projects use lightweight growing systems in which plants sit in trays of nutrient-rich water rather than soil.

The social effects may be as important as the environmental ones. Researchers who studied community rooftop gardens found that volunteers reported feeling more connected to their neighbours, and several schools now use roof spaces to teach children where food comes from. Critics point out that the amount of food produced is small compared with the needs of a large city, and that rooftop vegetables are frequently sold at higher prices than those from conventional farms.

Even so, city planners in several countries have begun to include green roofs in building regulations. Their main motivation is often not food at all, but the ability of plants to cool buildings in summer and to provide habitats for insects. Rooftop farming, it seems, is valued less as a solution to hunger than as one part of making cities more pleasant places to live.''',
    questions: [
      Question('Rooftop farming can reduce the cost of transporting food.', tfng, 0, 'Paragraph 1: growing food nearby "lowers transport costs".'),
      Question('All older buildings are strong enough to hold rooftop gardens.', tfng, 1, 'Paragraph 2: "Not every building can support the weight" and older roofs may need strengthening.'),
      Question('Most rooftop farms in Europe use soil-free systems.', tfng, 2, 'Europe is never mentioned, and no proportion is given.'),
      Question('Why do some projects grow plants in trays of water instead of soil?',
          ['Water-based systems produce larger vegetables', 'They weigh less than soil', 'Soil is difficult to buy in cities', 'Children find them easier to use'], 1,
          'Paragraph 2 describes them as "lightweight growing systems", chosen because roofs may not support wet soil.'),
      Question('What did researchers find about community rooftop gardens?',
          ['They produced more food than expected', 'Volunteers felt closer to their neighbours', 'Schools refused to use them', 'They lowered vegetable prices'], 1,
          'Paragraph 3: volunteers "reported feeling more connected to their neighbours".'),
      Question("What is planners' main reason for supporting green roofs?",
          ['To end food shortages', 'To cool buildings and support insects', 'To increase vegetable prices', 'To reduce traffic on roads'], 1,
          'Paragraph 4: the main motivation is cooling buildings and providing habitats for insects.'),
    ],
  ),
  PracticeSet(
    lang: Lang.en,
    skill: 'reading',
    title: 'Why we forget',
    passage: '''For more than a century, psychologists have tried to explain why memories fade. One early idea was that memories simply decay with time, like footprints in sand. Yet later studies suggested that time alone is a weak explanation. People often forget information from yesterday while remembering events from childhood in vivid detail.

A more influential theory is interference. According to this view, new learning can disrupt older memories, and old memories can make it harder to learn new information. A traveller who has used several different phone numbers, for example, may struggle to recall the current one because the earlier numbers keep coming to mind.

Some researchers also emphasise the role of retrieval. On this account, a memory may still be stored but the right cue to reach it is missing. This explains why a smell or a song can suddenly bring back an experience that seemed lost. It also helps to explain the common feeling of having a word "on the tip of the tongue".

Forgetting is not always a failure. Several scientists argue that the brain forgets selectively in order to work efficiently, discarding details that are no longer useful so that important patterns stand out. From this perspective, a perfect memory might be more of a burden than a gift. Practical advice for learners follows from these theories: spacing study sessions over time and testing oneself regularly both strengthen the cues needed to retrieve information later.''',
    questions: [
      Question('Early psychologists believed that memories fade as time passes.', tfng, 0, 'Paragraph 1: "One early idea was that memories simply decay with time".'),
      Question('Childhood memories are always more accurate than recent ones.', tfng, 2, 'The passage says childhood events can be remembered "in vivid detail" but says nothing about accuracy.'),
      Question('According to interference theory, old memories cannot affect new learning.', tfng, 1, 'Paragraph 2: "old memories can make it harder to learn new information".'),
      Question('The example of the phone numbers illustrates…', ['decay', 'interference', 'retrieval cues', 'selective forgetting'], 1,
          'It appears in the paragraph on interference: earlier numbers disrupt recall of the current one.'),
      Question('Why might a song bring back a memory that seemed lost?',
          ['It creates a new memory', 'It provides a retrieval cue', 'It slows memory decay', 'It removes interference'], 1,
          'Paragraph 3: the memory is stored but needs the right cue.'),
      Question('What advice does the writer give learners?',
          ['Study for long periods in one sitting', 'Avoid testing yourself too early', 'Space out study and test yourself', 'Focus on details rather than patterns'], 2,
          'Final sentence: spacing study sessions and regular self-testing strengthen retrieval cues.'),
    ],
  ),
];

const englishListeningSets = [
  PracticeSet(
    lang: Lang.en,
    skill: 'listening',
    title: 'Booking an evening course',
    lines: [
      DialogueLine('A', 'Good morning, Riverside College. How can I help?'),
      DialogueLine('B', "Hello. I'd like to book a place on the evening photography course."),
      DialogueLine('A', 'Certainly. That runs on Tuesdays from seven until nine, starting on the fourteenth of October.'),
      DialogueLine('B', 'Lovely. How many weeks is it?'),
      DialogueLine('A', "It's a ten-week course, and the fee is one hundred and twenty pounds."),
      DialogueLine('B', 'Is there a discount for students?'),
      DialogueLine('A', 'Yes, students pay ninety pounds if they show a valid student card.'),
      DialogueLine('B', "Great, I'm at the university. Do I need my own camera?"),
      DialogueLine('A', "You'll need one from week three. Before that, we lend cameras to everyone."),
      DialogueLine('A', 'Could I have your surname, please?'),
      DialogueLine('B', "It's Patel. P, A, T, E, L."),
      DialogueLine('A', "Thank you, Ms Patel. You'll receive a confirmation email this afternoon."),
    ],
    questions: [
      Question('On which day is the course?', ['Monday', 'Tuesday', 'Thursday'], 1, '"That runs on Tuesdays from seven until nine."'),
      Question('How long is the course?', ['Seven weeks', 'Nine weeks', 'Ten weeks'], 2, '"It\'s a ten-week course."'),
      Question('How much will Ms Patel pay?', ['£90', '£100', '£120'], 0, 'She is a student, and students pay ninety pounds.'),
      Question('When does she need her own camera?', ['From the first week', 'From week three', 'From week ten'], 1, '"You\'ll need one from week three."'),
      Question('How will the booking be confirmed?', ['By phone', 'By letter', 'By email'], 2, '"You\'ll receive a confirmation email this afternoon."'),
    ],
  ),
  PracticeSet(
    lang: Lang.en,
    skill: 'listening',
    title: 'A visit to the Harbour Museum',
    lines: [
      DialogueLine('A', 'Welcome to the Harbour Museum. Before you start, just a few quick points.'),
      DialogueLine('A', 'The museum has three floors. The ship models are on the ground floor, and the first floor tells the story of the old docks.'),
      DialogueLine('B', "Where's the café?"),
      DialogueLine('A', "The café is on the top floor, next to the viewing terrace. It closes at half past four, half an hour before the museum does."),
      DialogueLine('B', 'And can we take photographs?'),
      DialogueLine('A', 'Yes, everywhere except the map room, because the old maps are sensitive to light.'),
      DialogueLine('B', 'Is there a guided tour today?'),
      DialogueLine('A', "There's a free tour at two o'clock. It lasts forty-five minutes and starts by the main staircase."),
    ],
    questions: [
      Question('What is on the ground floor?', ['Old maps', 'Ship models', 'The café'], 1, '"The ship models are on the ground floor."'),
      Question('What time does the museum close?', ['4.30', '5.00', '5.30'], 1, 'The café closes at 4.30, half an hour before the museum, so the museum closes at 5.00.'),
      Question('Where are photographs not allowed?', ['The map room', 'The viewing terrace', 'The ground floor'], 0, 'Photos are allowed everywhere except the map room.'),
      Question('What time is the free tour?', ['12.00', '2.00', '2.45'], 1, '"There\'s a free tour at two o\'clock."'),
      Question('Where does the tour start?', ['At the café', 'At the main entrance', 'By the main staircase'], 2, '"It… starts by the main staircase."'),
    ],
  ),
];

const englishGrammarSet = PracticeSet(
  lang: Lang.en,
  skill: 'grammar',
  title: 'B2 grammar check',
  questions: [
    Question('If I ____ more time, I would learn another language.', ['have', 'had', 'will have', 'would have'], 1, 'Second conditional: if + past simple, would + infinitive.'),
    Question('She has lived in Bristol ____ 2019.', ['for', 'since', 'from', 'during'], 1, 'Use "since" with a point in time and the present perfect.'),
    Question('This is ____ most interesting book I have read.', ['a', 'an', 'the', '(no article)'], 2, 'Superlatives take "the".'),
    Question('The report ____ by the committee last week.', ['approved', 'was approved', 'has approved', 'is approving'], 1, 'Past simple passive: was/were + past participle.'),
    Question('By the time we arrived, the film ____.', ['already started', 'had already started', 'has already started', 'was already start'], 1, 'Past perfect for an action completed before another past action.'),
    Question('The number of students ____ increased steadily since 2010.', ['have', 'has', 'are', 'were'], 1, '"The number of" takes a singular verb.'),
    Question('He suggested ____ earlier to avoid the traffic.', ['to leave', 'leaving', 'leave', 'left'], 1, '"Suggest" is followed by the -ing form (or a that-clause).'),
    Question('Research ____ that regular sleep improves memory.', ['suggest', 'suggests', 'suggesting', 'are suggesting'], 1, '"Research" is uncountable and takes a singular verb.'),
  ],
);

class Scenario {
  const Scenario(this.title, this.description);
  final String title;
  final String description;
}

const englishScenarios = [
  Scenario('Free conversation', 'Chat about anything: your day, your plans, your interests.'),
  Scenario('Job interview', 'Interview for a graduate role at an international organisation.'),
  Scenario('Business meeting', 'Discuss a project delay with a colleague and agree next steps.'),
  Scenario('Diplomatic talks', 'Represent your country in a polite negotiation on a trade agreement.'),
  Scenario('Debate', "Argue for or against: 'Social media does more harm than good.'"),
  Scenario('Travel', 'Check in at a London hotel and ask for local recommendations.'),
  Scenario('Public speaking', 'Practise a short talk and get feedback.'),
  Scenario('Storytelling', 'Tell a story about a memorable experience.'),
];

const englishTopics = [
  'urban farming', 'sleep and memory', 'the history of tea', 'ocean plastics', 'bilingual children',
  'remote work', 'electric cars', 'bees and agriculture', 'museum design', 'the four-day working week',
  'space tourism', 'desert architecture', 'coral reefs', 'the psychology of habits', 'urban noise',
  'renewable energy storage', 'the history of maps', 'language extinction', 'food waste', 'citizen science',
  'microplastics in rivers', 'smart cities', 'the economics of sport', 'ancient trade routes', 'volcanoes and farming',
  'artificial light at night', 'migration of birds', 'the future of libraries', 'children and screen time',
  'traditional crafts', 'rice cultivation in Asia', 'the science of laughter', 'water desalination', 'urban cycling',
  'memory and music', 'the invention of paper', 'wind power at sea', 'ocean exploration',
];
