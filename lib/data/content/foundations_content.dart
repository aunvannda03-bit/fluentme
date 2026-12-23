// English Foundations: built-in reference notes. AI adds practice on top.

/// A grammar topic: short rules (form and use) with examples.
class GrammarNote {
  const GrammarNote(this.id, this.title, this.group, this.points, this.examples);
  final String id, title, group;
  final List<String> points;
  final List<String> examples;
}

const grammarNotes = <GrammarNote>[
  // ---- the 12 tenses
  GrammarNote('present_simple', 'Present simple', 'The 12 tenses', [
    'Form: subject + base verb (he/she/it + -s). Questions and negatives with do/does.',
    'Use: facts, habits, timetables and permanent situations.',
  ], ['The Ministry publishes its report every June.', 'Does the delegation arrive on Monday?']),
  GrammarNote('present_continuous', 'Present continuous', 'The 12 tenses', [
    'Form: am/is/are + verb-ing.',
    'Use: actions happening now or around now, temporary situations, and fixed future arrangements.',
  ], ['The committee is reviewing the draft at the moment.', 'We are meeting the ambassador tomorrow.']),
  GrammarNote('present_perfect', 'Present perfect', 'The 12 tenses', [
    'Form: have/has + past participle.',
    'Use: past actions with a result now, experiences, and situations from the past until now (with for/since). No finished time words (yesterday, in 2019).',
  ], ['Cambodia has signed the agreement.', 'I have worked here since 2022.']),
  GrammarNote('present_perfect_continuous', 'Present perfect continuous', 'The 12 tenses', [
    'Form: have/has been + verb-ing.',
    'Use: an activity that started in the past and is still continuing or has just stopped, focusing on duration.',
  ], ['The two sides have been negotiating for six hours.', 'She has been preparing the brief all morning.']),
  GrammarNote('past_simple', 'Past simple', 'The 12 tenses', [
    'Form: verb + -ed or irregular form (went, took). Questions and negatives with did.',
    'Use: finished actions at a finished time in the past.',
  ], ['The summit ended on Friday.', 'Did you attend the briefing last week?']),
  GrammarNote('past_continuous', 'Past continuous', 'The 12 tenses', [
    'Form: was/were + verb-ing.',
    'Use: an action in progress at a past moment, often interrupted by a past simple action.',
  ], ['I was writing the note when the minister called.', 'At 9 p.m. the delegates were still discussing the text.']),
  GrammarNote('past_perfect', 'Past perfect', 'The 12 tenses', [
    'Form: had + past participle.',
    'Use: an action completed before another past action or time.',
  ], ['By the time we arrived, the meeting had started.', 'They had already agreed the agenda.']),
  GrammarNote('past_perfect_continuous', 'Past perfect continuous', 'The 12 tenses', [
    'Form: had been + verb-ing.',
    'Use: the duration of an activity up to a point in the past.',
  ], ['The parties had been talking for months before they reached a deal.']),
  GrammarNote('future_simple', 'Future simple (will)', 'The 12 tenses', [
    'Form: will + base verb.',
    'Use: predictions, promises, offers and decisions made at the moment of speaking. Use "going to" for plans and evidence-based predictions.',
  ], ['I will send you the minutes this afternoon.', 'The new policy will probably reduce costs.']),
  GrammarNote('future_continuous', 'Future continuous', 'The 12 tenses', [
    'Form: will be + verb-ing.',
    'Use: an action in progress at a future time, or a planned future event.',
  ], ['This time next week I will be attending the ASEAN meeting.']),
  GrammarNote('future_perfect', 'Future perfect', 'The 12 tenses', [
    'Form: will have + past participle.',
    'Use: an action completed before a time in the future (often with "by").',
  ], ['By December we will have completed the review.']),
  GrammarNote('future_perfect_continuous', 'Future perfect continuous', 'The 12 tenses', [
    'Form: will have been + verb-ing.',
    'Use: the duration of an activity up to a point in the future.',
  ], ['In May she will have been working at the embassy for five years.']),
  // ---- structures
  GrammarNote('parts_of_speech', 'Parts of speech', 'Structures', [
    'Nouns name things (policy, treaty); pronouns replace nouns (it, they); verbs show actions or states (negotiate, be).',
    'Adjectives describe nouns (bilateral talks); adverbs describe verbs, adjectives or sentences (carefully, very, however).',
    'Prepositions show relations (on, between); conjunctions join ideas (and, because, although); determiners come before nouns (the, this, several).',
  ], ['The (determiner) senior (adjective) diplomat (noun) spoke (verb) calmly (adverb) at (preposition) the conference.']),
  GrammarNote('sentence_structures', 'Sentence structures', 'Structures', [
    'Basic order: Subject + Verb + Object/Complement + Place + Time.',
    'Simple sentence: one clause. Compound: two main clauses joined by and/but/so. Complex: a main clause + a subordinate clause (because, although, when, if, which).',
    'Compound-complex: two main clauses and at least one subordinate clause.',
  ], ['The minister signed the agreement in Phnom Penh yesterday.', 'Although the talks were difficult, both sides agreed, and the summit ended on time.']),
  GrammarNote('voice', 'Active and passive voice', 'Structures', [
    'Active: the subject does the action. Passive: be + past participle; the subject receives the action.',
    'Use the passive when the doer is unknown, unimportant or obvious, and in formal reports. Add "by + agent" only when it matters.',
  ], ['Active: The council approved the budget.', 'Passive: The budget was approved (by the council).', 'Passive with modal: The report must be submitted by Friday.']),
  GrammarNote('reported_speech', 'Direct and indirect speech', 'Structures', [
    'Direct speech quotes the exact words: She said, "I am ready."',
    'Indirect (reported) speech usually moves the tense back one step: am → was, will → would, have done → had done; pronouns and time words change (today → that day).',
    'Reported questions use statement word order: He asked where the meeting was.',
  ], ['"We will support the proposal," the delegate said. → The delegate said (that) they would support the proposal.', 'She asked if I had read the note.']),
  GrammarNote('conditionals', 'Conditional sentences', 'Structures', [
    'Zero: If + present, present — general truths.',
    'First: If + present, will + verb — real future possibilities.',
    'Second: If + past, would + verb — unreal or unlikely present/future.',
    'Third: If + past perfect, would have + past participle — unreal past. Mixed conditionals combine second and third.',
  ], ['If prices rise, demand falls.', 'If they accept, we will sign today.', 'If I were the chair, I would call a break.', 'If we had known, we would have acted sooner.']),
  GrammarNote('relative_clauses', 'Relative clauses', 'Structures', [
    'Use who (people), which (things), that (people/things in defining clauses), whose (possession), where (places), when (times).',
    'Defining clauses identify (no commas). Non-defining clauses add extra information (with commas; never "that").',
  ], ['The diplomat who negotiated the deal has retired.', 'The treaty, which was signed in 1961, is still in force.']),
  GrammarNote('articles_preps_conj', 'Articles, prepositions and conjunctions', 'Structures', [
    'a/an: one of many, first mention. the: a specific or unique thing, already known. No article: general plural or uncountable nouns (Trade is growing).',
    'Prepositions of time: at 9 a.m., on Monday, in June/2026. Place: at the embassy, in Cambodia, on the agenda. Dependent prepositions: responsible for, agree on/with, depend on.',
    'Conjunctions: and, but, or, so (coordinating); because, although, while, unless, so that (subordinating); however/therefore start a new sentence or clause after a semicolon.',
  ], ['The Ambassador arrived at the airport on Monday.', 'Although the deadline was short, the team agreed on a draft.']),
];

/// A phrasal verb or an idiom.
class Expression {
  const Expression(this.text, this.meaning, this.example);
  final String text, meaning, example;
}

const phrasalVerbs = <Expression>[
  Expression('bring up', 'to mention a subject', 'She brought up the question of funding at the meeting.'),
  Expression('carry out', 'to do or complete a task', 'The ministry carried out a full review.'),
  Expression('come up with', 'to think of an idea or plan', 'The mediator came up with a compromise.'),
  Expression('draw up', 'to prepare a written document', 'Lawyers drew up the agreement overnight.'),
  Expression('follow up (on)', 'to take further action on something', 'I will follow up on your request tomorrow.'),
  Expression('go over', 'to examine or check carefully', "Let's go over the draft once more."),
  Expression('hand in', 'to give work to someone in authority', 'Please hand in your report by Friday.'),
  Expression('look into', 'to investigate', 'The committee will look into the complaint.'),
  Expression('put forward', 'to suggest an idea or plan for discussion', 'Thailand put forward a new proposal.'),
  Expression('set up', 'to establish or arrange', 'They set up a joint working group.'),
  Expression('take over', 'to take control or responsibility', 'The deputy will take over while the director is away.'),
  Expression('turn down', 'to refuse an offer or request', 'The government turned down the invitation.'),
  Expression('back down', 'to withdraw a claim or position', 'Neither side was willing to back down.'),
  Expression('break down', 'to fail (talks, machines)', 'Negotiations broke down over the border issue.'),
  Expression('call off', 'to cancel', 'The visit was called off because of the storm.'),
  Expression('point out', 'to draw attention to a fact', 'He pointed out a mistake in the figures.'),
  Expression('run out of', 'to have no more of something', 'We are running out of time.'),
  Expression('sort out', 'to solve a problem or organise', 'Can you sort out the visa issue?'),
  Expression('stand for', 'to represent (abbreviations, values)', 'ASEAN stands for the Association of Southeast Asian Nations.'),
  Expression('take into account', 'to consider', 'The plan takes local needs into account.'),
  Expression('work out', 'to find a solution; to calculate', 'The two teams worked out the details.'),
  Expression('deal with', 'to handle a problem or task', 'The consular section deals with passports.'),
  Expression('get across', 'to communicate an idea clearly', 'She got her message across clearly.'),
  Expression('lay out', 'to explain or present in detail', 'The minister laid out the new strategy.'),
  Expression('phase out', 'to stop using gradually', 'The country will phase out coal plants by 2040.'),
  Expression('step down', 'to resign from a position', 'The chair stepped down after ten years.'),
  Expression('narrow down', 'to reduce the number of options', "Let's narrow down the list to three candidates."),
  Expression('iron out', 'to resolve small problems or differences', 'The experts ironed out the final differences.'),
  Expression('push back', 'to postpone; to resist', 'The deadline was pushed back to March.'),
  Expression('reach out (to)', 'to contact someone to offer or ask for help', 'We reached out to our partners in Jakarta.'),
];

const idioms = <Expression>[
  Expression('common ground', 'shared interests or opinions', 'The two delegations found common ground on trade.'),
  Expression('a win-win situation', 'an outcome that benefits everyone', 'The agreement is a win-win situation for both countries.'),
  Expression('break the ice', 'to make people feel relaxed at the start', 'The host broke the ice with a short story.'),
  Expression('on the same page', 'in agreement; understanding the same thing', 'Before the meeting, make sure we are on the same page.'),
  Expression('the ball is in their court', 'it is their turn to act or decide', 'We have made our offer; the ball is in their court.'),
  Expression('meet someone halfway', 'to compromise', 'We are prepared to meet you halfway on the timetable.'),
  Expression('a red line', 'a limit that must not be crossed', 'Sovereignty is a red line for our government.'),
  Expression('keep someone in the loop', 'to keep someone informed', 'Please keep me in the loop on the negotiations.'),
  Expression('touch base', 'to make brief contact', "Let's touch base after the session."),
  Expression('behind closed doors', 'in private, not in public', 'The talks were held behind closed doors.'),
  Expression('back to square one', 'back to the beginning after failing', 'If they reject the text, we are back to square one.'),
  Expression('a level playing field', 'a fair situation for everyone', 'Small exporters want a level playing field.'),
  Expression('think outside the box', 'to think creatively', 'We need to think outside the box to break the deadlock.'),
  Expression('read between the lines', 'to understand the hidden meaning', 'Reading between the lines, they are ready to compromise.'),
  Expression('a bone of contention', 'a subject of disagreement', 'Fishing rights remain a bone of contention.'),
  Expression('hammer out (a deal)', 'to reach an agreement after long discussion', 'Negotiators hammered out a deal at dawn.'),
  Expression('save face', 'to avoid embarrassment or loss of respect', 'The wording allows both sides to save face.'),
  Expression('a stumbling block', 'a problem that prevents progress', 'Funding is the main stumbling block.'),
  Expression('the bottom line', 'the most important fact', 'The bottom line is that we need a ceasefire.'),
  Expression('take the floor', 'to begin speaking in a meeting', 'I now give the floor to the delegate of Japan.'),
  Expression('table a proposal', '(British English) to present a proposal for discussion', 'France tabled a proposal on climate finance.'),
  Expression('in good faith', 'honestly and sincerely', 'Both parties negotiated in good faith.'),
  Expression('a diplomatic incident', 'a situation causing tension between countries', 'The remarks caused a minor diplomatic incident.'),
  Expression('extend an olive branch', 'to offer peace or reconciliation', 'The president extended an olive branch to his neighbours.'),
  Expression('play hardball', 'to be tough and uncompromising', 'Their negotiators are playing hardball on tariffs.'),
];

/// A professional text type with its structure and useful phrases.
class WritingGuide {
  const WritingGuide(this.id, this.title, this.structure, this.phrases, this.tips);
  final String id, title;
  final List<String> structure, phrases, tips;
}

const writingGuides = <WritingGuide>[
  WritingGuide('email', 'Formal email', [
    'Subject line: short and specific.',
    'Greeting: Dear Mr/Ms + surname, (Dear Sir or Madam, if unknown).',
    'Opening: the purpose in one sentence.',
    'Body: one main point per paragraph; requests clearly stated.',
    'Closing: next step or thanks; Kind regards / Yours sincerely + full name and title.',
  ], [
    'I am writing to enquire about / to confirm / to follow up on …',
    'I would be grateful if you could …',
    'Please find attached …',
    'Should you require any further information, please do not hesitate to contact me.',
    'I look forward to hearing from you.',
  ], ['No contractions (I am, not I\'m) or slang.', 'Keep paragraphs short; one request per sentence.']),
  WritingGuide('letter', 'Official letter', [
    "Sender's address and date (e.g. 23 December 2026), recipient's name, title and address.",
    'Reference number and subject line.',
    'Salutation: Dear Minister / Dear Director-General / Dear Mr Sok,',
    'Introduction (purpose), main body (details, reasons), conclusion (action requested).',
    'Complimentary close: Yours sincerely (name known) / Yours faithfully (name unknown); signature, name, title.',
  ], [
    'With reference to your letter of 12 December, …',
    'I have the honour to inform you that …',
    'We should be grateful if you would …',
    'Please accept the assurances of my highest consideration.',
  ], ['Use the full official titles of people and institutions.', 'Be precise with dates, numbers and references.']),
  WritingGuide('report', 'Report', [
    'Title, author, date, and who it is for.',
    'Executive summary: the key findings and recommendations in a few lines.',
    'Introduction: purpose and scope; methodology if relevant.',
    'Findings: headed sections, facts and figures, neutral tone.',
    'Conclusions and recommendations: numbered, clear and actionable.',
  ], [
    'The purpose of this report is to …',
    'The findings indicate that …',
    'It is recommended that … (+ base verb, e.g. that the ministry review …)',
    'In conclusion, …',
  ], ['Use headings and numbered points.', 'Prefer the passive and impersonal phrases in findings.']),
  WritingGuide('minutes', 'Meeting minutes', [
    'Title, date, time and place of the meeting.',
    'Present / Apologies (absent) / Chair / Minute-taker.',
    'Agenda items numbered; for each: discussion summary, decisions, action points.',
    'Action points: what, who, by when.',
    'Date of the next meeting; approval line.',
  ], [
    'The Chair opened the meeting at 9.00 a.m.',
    'It was agreed that …',
    'Mr Dara raised concerns about …',
    'ACTION: Ms Lina to circulate the draft by 5 January.',
    'There being no other business, the meeting closed at 11.30 a.m.',
  ], ['Write in the past tense and the third person.', 'Record decisions, not every word said.']),
  WritingGuide('diplomatic', 'Diplomatic correspondence', [
    'Note verbale: third person, from one ministry or embassy to another, unsigned but initialled and stamped.',
    'Opening compliment: The Embassy of … presents its compliments to the Ministry of Foreign Affairs of … and has the honour to …',
    'Body: the request, information or proposal, with references.',
    'Closing compliment: … avails itself of this opportunity to renew to the Ministry the assurances of its highest consideration.',
    'Place, date and stamp.',
  ], [
    'has the honour to inform the Ministry that …',
    'would be grateful if the Ministry could …',
    'With reference to the Ministry\'s Note No. … dated …',
  ], ['Always third person in a note verbale (the Embassy, the Ministry), never I or you.', 'Check the official names, titles and protocol order.']),
];
