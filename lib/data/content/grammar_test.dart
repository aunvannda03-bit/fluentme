// 50 British English grammar questions (B1–C1), written for FluentMe.

class GQ {
  const GQ(this.topic, this.q, this.options, this.answer, this.explain);
  final String topic;
  final String q;
  final List<String> options;
  final int answer;
  final String explain;
}

const grammarTest = <GQ>[
  // Tenses
  GQ('Tenses', 'I ___ in Phnom Penh since 2019.', ['live', 'am living', 'have lived', 'lived'], 2, 'Present perfect with "since" for a situation that started in the past and continues now.'),
  GQ('Tenses', 'By the time the minister arrived, the meeting ___.', ['already started', 'had already started', 'has already started', 'was already start'], 1, 'Past perfect for an action completed before another past action.'),
  GQ('Tenses', 'Look at those clouds. It ___ rain.', ['is going to', 'will', 'is raining', 'rains'], 0, '"Be going to" for a prediction based on present evidence.'),
  GQ('Tenses', 'While I ___ the report, the phone rang.', ['wrote', 'was writing', 'have written', 'had written'], 1, 'Past continuous for a longer action interrupted by a shorter one.'),
  GQ('Tenses', 'This time next year, she ___ at the embassy in London.', ['works', 'will be working', 'has worked', 'is work'], 1, 'Future continuous for an action in progress at a future time.'),
  GQ('Tenses', 'The delegation ___ the agreement last Tuesday.', ['has signed', 'signed', 'have signed', 'was signing'], 1, 'Past simple with a finished time expression ("last Tuesday").'),
  GQ('Tenses', 'How long ___ English before you took the IELTS test?', ['did you study', 'had you been studying', 'have you studied', 'are you studying'], 1, 'Past perfect continuous for duration up to a point in the past.'),
  GQ('Tenses', 'By 2030, the government ___ the new railway.', ['will complete', 'will have completed', 'completes', 'is completing'], 1, 'Future perfect for an action finished before a future time.'),
  // Conditionals
  GQ('Conditionals', 'If it ___ tomorrow, the ceremony will be held indoors.', ['will rain', 'rains', 'rained', 'would rain'], 1, 'First conditional: if + present simple, will + infinitive.'),
  GQ('Conditionals', 'If I ___ you, I would accept the offer.', ['am', 'was being', 'were', 'will be'], 2, 'Second conditional: "If I were you" is the standard form for advice.'),
  GQ('Conditionals', 'If the talks had continued, they ___ an agreement.', ['would reach', 'would have reached', 'reached', 'will have reached'], 1, 'Third conditional: if + past perfect, would have + past participle.'),
  GQ('Conditionals', '___ you need any further information, please contact the Embassy.', ['Should', 'Would', 'Unless', 'Were'], 0, 'Formal inverted conditional: "Should you need…" = "If you need…".'),
  GQ('Conditionals', 'We will not sign ___ our concerns are addressed.', ['if', 'unless', 'provided', 'otherwise'], 1, '"Unless" means "if not".'),
  // Passive
  GQ('Passive', 'The resolution ___ by consensus yesterday.', ['adopted', 'was adopted', 'has adopted', 'is adopting'], 1, 'Past simple passive: was/were + past participle.'),
  GQ('Passive', 'A new trade agreement ___ at the moment.', ['is negotiated', 'is being negotiated', 'has negotiated', 'negotiates'], 1, 'Present continuous passive for an action in progress now.'),
  GQ('Passive', 'The report must ___ by Friday.', ['submit', 'be submitted', 'submitted', 'being submitted'], 1, 'Modal passive: modal + be + past participle.'),
  GQ('Passive', 'It ___ that the economy will grow by 5% next year.', ['expects', 'is expected', 'expected', 'has expecting'], 1, 'Impersonal passive: "It is expected that…" is common in formal reports.'),
  // Articles
  GQ('Articles', '___ United Nations was founded in 1945.', ['A', 'An', 'The', '—'], 2, 'Use "the" with names of organisations that include common nouns.'),
  GQ('Articles', 'She is ___ honest diplomat.', ['a', 'an', 'the', '—'], 1, '"An" before a vowel sound: "honest" begins with a silent h.'),
  GQ('Articles', '___ education is a key priority for the government.', ['The', 'An', 'A', '—'], 3, 'No article with uncountable nouns used in a general sense.'),
  GQ('Articles', 'He works as ___ interpreter at ___ Ministry of Foreign Affairs.', ['an / the', 'a / a', 'the / a', '— / the'], 0, '"An interpreter" (job, vowel sound) and "the Ministry" (a specific institution).'),
  // Prepositions
  GQ('Prepositions', 'The meeting will take place ___ Monday ___ 9 a.m.', ['in / at', 'on / at', 'at / on', 'on / in'], 1, '"On" with days, "at" with clock times.'),
  GQ('Prepositions', 'Cambodia has been a member of ASEAN ___ 1999.', ['for', 'since', 'from', 'during'], 1, '"Since" with a point in time; "for" with a period.'),
  GQ('Prepositions', 'The minister is responsible ___ trade policy.', ['of', 'for', 'about', 'with'], 1, 'Responsible for something.'),
  GQ('Prepositions', 'We are committed ___ the peaceful settlement of disputes.', ['to', 'for', 'with', 'on'], 0, 'Committed to + noun / -ing.'),
  GQ('Prepositions', 'The delegates agreed ___ the final text.', ['about', 'on', 'with', 'at'], 1, 'Agree on a decision or text; agree with a person or opinion.'),
  // Relative clauses
  GQ('Relative clauses', 'The diplomat ___ spoke at the conference is from Japan.', ['which', 'who', 'whose', 'whom'], 1, '"Who" for people as the subject of the relative clause.'),
  GQ('Relative clauses', 'The country ___ economy grew fastest was Vietnam.', ['which', 'that', 'whose', 'who'], 2, '"Whose" shows possession.'),
  GQ('Relative clauses', 'The treaty, ___ was signed in 1961, governs diplomatic relations.', ['that', 'which', 'what', 'who'], 1, 'Non-defining relative clauses (with commas) use "which", not "that".'),
  GQ('Relative clauses', 'This is the city ___ the summit was held.', ['which', 'where', 'when', 'that'], 1, '"Where" for places.'),
  // Modals
  GQ('Modals', 'You ___ bring your passport; it is required for entry.', ['must', 'might', 'needn\'t', 'could'], 0, '"Must" for obligation.'),
  GQ('Modals', 'You ___ have told me earlier. I could have helped.', ['must', 'should', 'can', 'would'], 1, '"Should have + past participle" for criticism or regret about the past.'),
  GQ('Modals', 'He ___ be at the office; his car is outside.', ['can\'t', 'must', 'shouldn\'t', 'needn\'t'], 1, '"Must" for a logical deduction that something is true.'),
  GQ('Modals', 'You ___ wear a suit to the reception, but you can if you like.', ['mustn\'t', 'don\'t have to', 'can\'t', 'shouldn\'t'], 1, '"Don\'t have to" = it is not necessary. "Mustn\'t" = it is forbidden.'),
  // Reported speech
  GQ('Reported speech', '"We will support the proposal," she said. → She said they ___ the proposal.', ['will support', 'would support', 'supported', 'have supported'], 1, 'Backshift: will → would.'),
  GQ('Reported speech', 'He asked me where ___.', ['did I work', 'I worked', 'do I work', 'I am work'], 1, 'Reported questions use statement word order.'),
  GQ('Reported speech', 'The spokesperson denied ___ the documents.', ['to leak', 'leaking', 'leak', 'that leak'], 1, '"Deny" + -ing.'),
  // Gerunds and infinitives
  GQ('Gerunds & infinitives', 'The two sides agreed ___ talks next month.', ['resuming', 'to resume', 'resume', 'resumed'], 1, '"Agree" + to-infinitive.'),
  GQ('Gerunds & infinitives', 'I look forward to ___ from you.', ['hear', 'hearing', 'heard', 'be hearing'], 1, '"Look forward to" + -ing ("to" is a preposition here).'),
  GQ('Gerunds & infinitives', 'She suggested ___ the meeting until Friday.', ['to postpone', 'postponing', 'postpone', 'postponed'], 1, '"Suggest" + -ing (or "suggest that…").'),
  GQ('Gerunds & infinitives', 'We stopped ___ coffee before the next session.', ['having', 'to have', 'have', 'had'], 1, '"Stop to do" = stop in order to do something.'),
  // Comparatives
  GQ('Comparatives', 'This year\'s exports are ___ than last year\'s.', ['more high', 'higher', 'highest', 'the higher'], 1, 'One-syllable adjectives add -er.'),
  GQ('Comparatives', 'The more you practise, ___ you become.', ['the more confident', 'more confident', 'the most confident', 'most confident'], 0, 'Double comparative: the more…, the more…'),
  GQ('Comparatives', 'It is ___ important issue on the agenda.', ['the more', 'most', 'the most', 'more'], 2, 'Superlative: the most + adjective.'),
  // Quantifiers and agreement
  GQ('Agreement', 'Neither the minister nor his advisers ___ available for comment.', ['was', 'were', 'is', 'has been'], 1, 'With "neither…nor", the verb agrees with the nearer subject ("advisers").'),
  GQ('Agreement', 'There ___ little evidence to support the claim.', ['are', 'is', 'were', 'have'], 1, '"Evidence" is uncountable: there is little evidence.'),
  GQ('Agreement', 'Each of the delegations ___ a statement.', ['have made', 'has made', 'make', 'were making'], 1, '"Each" takes a singular verb.'),
  // Linking and formal structures
  GQ('Linking', '___ the heavy rain, the ceremony went ahead.', ['Although', 'Despite', 'However', 'Even'], 1, '"Despite" + noun. "Although" needs a clause.'),
  GQ('Linking', 'Not only ___ the agreement, but they also promised funding.', ['they signed', 'did they sign', 'they did sign', 'signed they'], 1, 'Inversion after "Not only" at the start of a sentence.'),
  GQ('Linking', 'The talks were productive. ___, several issues remain unresolved.', ['Therefore', 'Nevertheless', 'Because', 'Moreover'], 1, '"Nevertheless" introduces a contrast.'),
];
