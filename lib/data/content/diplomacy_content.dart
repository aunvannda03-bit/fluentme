import 'package:material_ui/material_ui.dart';

/// Diplomatic English Academy reference content.
///
/// Definitions and example sentences here were written for FluentMe learners.
/// They are NOT official UN or WTO definitions and are never presented as
/// quotations from official documents. Each category links to the official
/// terminology resource so learners can check the authoritative wording.

enum DipCat { diplomacy, un, geopolitics, trade, policy }

extension DipCatX on DipCat {
  String get label => switch (this) {
        DipCat.diplomacy => 'Diplomacy',
        DipCat.un => 'United Nations',
        DipCat.geopolitics => 'Geopolitics',
        DipCat.trade => 'Trade & Economy',
        DipCat.policy => 'Policy & Research',
      };
  IconData get icon => switch (this) {
        DipCat.diplomacy => Icons.account_balance_rounded,
        DipCat.un => Icons.public_rounded,
        DipCat.geopolitics => Icons.travel_explore_rounded,
        DipCat.trade => Icons.directions_boat_rounded,
        DipCat.policy => Icons.description_rounded,
      };
  Color get color => switch (this) {
        DipCat.diplomacy => const Color(0xFF1B3F86),
        DipCat.un => const Color(0xFF2F80ED),
        DipCat.geopolitics => const Color(0xFF0FA3B1),
        DipCat.trade => const Color(0xFF1F9D57),
        DipCat.policy => const Color(0xFFB7791F),
      };

  /// Official resource for checking terminology in this field.
  (String, String) get reference => switch (this) {
        DipCat.trade => ('WTO Glossary', 'https://www.wto.org/english/thewto_e/glossary_e/glossary_e.htm'),
        _ => ('UNTERM (UN terminology database)', 'https://unterm.un.org/'),
      };
}

class DipTerm {
  const DipTerm({
    required this.term,
    required this.pos,
    required this.ipa,
    required this.cefr,
    required this.cat,
    required this.def,
    required this.km,
    required this.context,
    required this.examples,
    this.coll = const [],
    this.syn = const [],
    this.ant = const [],
    this.mistake = '',
    this.related = const [],
  });
  final String term;
  final String pos;

  /// British English (RP) pronunciation.
  final String ipa;
  final String cefr;
  final DipCat cat;

  /// Plain-English learner definition written for FluentMe.
  final String def;

  /// Khmer translation or explanation.
  final String km;

  /// When and how the term is used in formal settings.
  final String context;
  final List<String> examples;
  final List<String> coll;
  final List<String> syn;
  final List<String> ant;
  final String mistake;
  final List<String> related;
}

const dipTerms = <DipTerm>[
  // ------------------------------------------------------------ diplomacy
  DipTerm(
    term: 'sovereignty', pos: 'noun', ipa: '/ˈsɒvrənti/', cefr: 'C1', cat: DipCat.diplomacy,
    def: 'The full right and power of a state to govern itself without interference from outside.',
    km: 'អធិបតេយ្យភាព',
    context: 'Used in statements about independence, borders and non-interference, often paired with "territorial integrity".',
    examples: ['Respect for sovereignty is a cornerstone of international law.', 'The minister stressed that the decision was a matter of national sovereignty.'],
    coll: ['national sovereignty', 'respect sovereignty', 'violate sovereignty', 'sovereignty over'],
    syn: ['independence', 'self-government', 'autonomy'], ant: ['dependence', 'subjugation'],
    mistake: 'The "g" is silent: say /ˈsɒvrənti/, not "sov-reign-ty" with a hard g. Use "sovereignty over a territory", not "sovereignty on".',
    related: ['territorial integrity', 'non-interference', 'self-determination'],
  ),
  DipTerm(
    term: 'bilateral', pos: 'adjective', ipa: '/baɪˈlætərəl/', cefr: 'B2', cat: DipCat.diplomacy,
    def: 'Involving two countries or two sides.',
    km: 'ទ្វេភាគី',
    context: 'Describes meetings, relations and agreements between exactly two states.',
    examples: ['The two foreign ministers held bilateral talks on the margins of the summit.', 'Bilateral trade between the two countries has doubled in a decade.'],
    coll: ['bilateral relations', 'bilateral talks', 'bilateral agreement', 'bilateral meeting'],
    syn: ['two-sided', 'reciprocal'], ant: ['multilateral', 'unilateral'],
    mistake: 'Do not say "a bilateral meeting between three countries"; that is a trilateral meeting.',
    related: ['multilateral', 'unilateral', 'reciprocity'],
  ),
  DipTerm(
    term: 'multilateral', pos: 'adjective', ipa: '/ˌmʌltiˈlætərəl/', cefr: 'C1', cat: DipCat.diplomacy,
    def: 'Involving three or more countries or parties.',
    km: 'ពហុភាគី',
    context: 'Common when describing the UN system, regional bodies and broad agreements.',
    examples: ['Climate change can only be addressed through multilateral cooperation.', 'The country has consistently supported multilateral institutions.'],
    coll: ['multilateral cooperation', 'multilateral forum', 'multilateral system', 'multilateralism'],
    syn: ['many-sided', 'collective'], ant: ['bilateral', 'unilateral'],
    mistake: 'The noun for the approach is "multilateralism", not "multilaterality".',
    related: ['bilateral', 'consensus', 'Member State'],
  ),
  DipTerm(
    term: 'communiqué', pos: 'noun', ipa: '/kəˈmjuːnɪkeɪ/', cefr: 'C1', cat: DipCat.diplomacy,
    def: 'An official statement, usually issued after a meeting or summit.',
    km: 'សេចក្តីថ្លែងការណ៍ផ្លូវការ (ច្រើនតែចេញក្រោយកិច្ចប្រជុំ)',
    context: 'A "joint communiqué" records what leaders or ministers agreed at the end of a meeting.',
    examples: ['The ministers issued a joint communiqué at the end of the meeting.', 'The final communiqué reaffirmed support for regional stability.'],
    coll: ['joint communiqué', 'issue a communiqué', 'final communiqué'],
    syn: ['official statement', 'declaration'],
    mistake: 'Stress is on the second syllable: com-MU-ni-qué. Not used for informal messages.',
    related: ['declaration', 'press release', 'summit'],
  ),
  DipTerm(
    term: 'envoy', pos: 'noun', ipa: '/ˈenvɔɪ/', cefr: 'C1', cat: DipCat.diplomacy,
    def: 'A person sent by a government or organisation to represent it, often on a special mission.',
    km: 'បេសកជន / តំណាងពិសេស',
    context: 'Often "special envoy" for a person given a specific task such as mediation.',
    examples: ['The Secretary-General appointed a special envoy to support the peace talks.', 'The envoy met both parties separately before the talks resumed.'],
    coll: ['special envoy', 'appoint an envoy', 'peace envoy'],
    syn: ['emissary', 'representative'],
    mistake: 'Pronounced EN-voy. An envoy is a person, not a document.',
    related: ['ambassador', 'mediation', 'mandate'],
  ),
  DipTerm(
    term: 'credentials', pos: 'noun (plural)', ipa: '/krəˈdenʃlz/', cefr: 'C1', cat: DipCat.diplomacy,
    def: 'The formal letters an ambassador gives to a head of state to show they are the official representative.',
    km: 'លិខិតតាំងតែង (សម្រាប់ឯកអគ្គរដ្ឋទូត)',
    context: 'A new ambassador "presents their credentials" before officially starting work.',
    examples: ['The new ambassador presented her credentials to the King this morning.', 'He cannot begin his official duties until he has presented his credentials.'],
    coll: ['present credentials', 'letters of credence'],
    syn: ['letters of credence'],
    mistake: 'In this sense always plural: "presented his credentials", not "his credential".',
    related: ['ambassador', 'accreditation', 'protocol'],
  ),
  DipTerm(
    term: 'protocol', pos: 'noun', ipa: '/ˈprəʊtəkɒl/', cefr: 'B2', cat: DipCat.diplomacy,
    def: '1) The formal rules of behaviour and ceremony in official settings. 2) An agreement that adds to or amends a treaty.',
    km: 'ពិធីការ (ក្បួនពិធីផ្លូវការ); ពិធីសារ (ឯកសារបន្ថែមលើសន្ធិសញ្ញា)',
    context: 'Ministries have a protocol department that handles visits, seating and ceremonies.',
    examples: ['According to protocol, the head of state is greeted first.', 'The protocol to the convention entered into force last year.'],
    coll: ['diplomatic protocol', 'breach of protocol', 'optional protocol', 'protocol officer'],
    syn: ['etiquette', 'procedure'],
    mistake: 'Say "a breach of protocol", not "a break of protocol".',
    related: ['credentials', 'treaty', 'convention'],
  ),
  DipTerm(
    term: 'rapprochement', pos: 'noun', ipa: '/ræˈprɒʃmɒ̃/', cefr: 'C2', cat: DipCat.diplomacy,
    def: 'The return of friendly relations between countries after a period of tension.',
    km: 'ការស្តារ ឬផ្សះផ្សាទំនាក់ទំនងល្អឡើងវិញ',
    context: 'Used by analysts and diplomats to describe improving relations between former rivals.',
    examples: ['The visit was seen as a sign of rapprochement between the two neighbours.', 'Economic ties helped to sustain the rapprochement.'],
    coll: ['a rapprochement between', 'diplomatic rapprochement', 'seek a rapprochement'],
    syn: ['reconciliation', 'détente'], ant: ['estrangement', 'rupture'],
    mistake: 'A French loanword: the final "ment" is nasal, not "-ment" as in "government".',
    related: ['de-escalation', 'détente', 'normalisation'],
  ),
  DipTerm(
    term: 'de-escalation', pos: 'noun', ipa: '/ˌdiːeskəˈleɪʃn/', cefr: 'C1', cat: DipCat.diplomacy,
    def: 'Action taken to reduce tension or the intensity of a conflict.',
    km: 'ការកាត់បន្ថយភាពតានតឹង',
    context: 'A frequent call in statements about crises: "we urge all parties to pursue de-escalation".',
    examples: ['The foreign ministers called for immediate de-escalation.', 'Confidence-building measures can support de-escalation along the border.'],
    coll: ['call for de-escalation', 'urgent de-escalation', 'de-escalate tensions'],
    syn: ['reduction of tension', 'calming'], ant: ['escalation'],
    mistake: 'Use the verb correctly: "de-escalate the situation", not "de-escalation the situation".',
    related: ['restraint', 'ceasefire', 'confidence-building measures'],
  ),
  DipTerm(
    term: 'consensus', pos: 'noun', ipa: '/kənˈsensəs/', cefr: 'B2', cat: DipCat.diplomacy,
    def: 'General agreement among all members of a group, often reached without a vote.',
    km: 'ការឯកភាពគ្នា / មតិឯកច្ឆន្ទ',
    context: 'Many international bodies adopt texts "by consensus", meaning no member objects.',
    examples: ['The text was adopted by consensus after two weeks of negotiation.', 'There is a growing consensus on the need for reform.'],
    coll: ['reach consensus', 'adopt by consensus', 'build consensus', 'broad consensus'],
    syn: ['general agreement', 'accord'], ant: ['disagreement', 'division'],
    mistake: 'Spelt with "s" twice (con-SEN-sus), not "concensus". Avoid "general consensus of opinion" (repetitive).',
    related: ['multilateral', 'adopt', 'abstain'],
  ),
  DipTerm(
    term: 'non-interference', pos: 'noun', ipa: '/ˌnɒn ɪntəˈfɪərəns/', cefr: 'C1', cat: DipCat.diplomacy,
    def: 'The principle that one state should not get involved in the internal affairs of another.',
    km: 'គោលការណ៍មិនជ្រៀតជ្រែកកិច្ចការផ្ទៃក្នុង',
    context: 'Central to ASEAN diplomacy and often cited together with sovereignty.',
    examples: ['The principle of non-interference has guided regional diplomacy for decades.', 'Critics argue that non-interference should not prevent humanitarian assistance.'],
    coll: ['principle of non-interference', 'non-interference in internal affairs'],
    syn: ['non-intervention'], ant: ['intervention', 'interference'],
    mistake: 'Say "non-interference in", not "non-interference to".',
    related: ['sovereignty', 'territorial integrity'],
  ),

  // ------------------------------------------------------------ UN
  DipTerm(
    term: 'resolution', pos: 'noun', ipa: '/ˌrezəˈluːʃn/', cefr: 'B2', cat: DipCat.un,
    def: 'A formal text expressing the decision or opinion of a body such as the General Assembly or Security Council.',
    km: 'សេចក្តីសម្រេច (របស់អង្គការអន្តរជាតិ)',
    context: 'Resolutions are drafted, negotiated, co-sponsored and then adopted, often by vote.',
    examples: ['The draft resolution was adopted by a recorded vote.', 'Several delegations asked to co-sponsor the resolution.'],
    coll: ['draft resolution', 'adopt a resolution', 'co-sponsor a resolution', 'implement a resolution'],
    syn: ['decision', 'motion'],
    mistake: 'Resolutions are "adopted", not "accepted" or "passed through". "Passed" is acceptable but less formal.',
    related: ['adopt', 'veto', 'abstain'],
  ),
  DipTerm(
    term: 'adopt', pos: 'verb', ipa: '/əˈdɒpt/', cefr: 'B2', cat: DipCat.un,
    def: 'To formally approve and accept a text such as a resolution, report or agenda.',
    km: 'អនុម័ត',
    context: 'The standard verb for approving texts in meetings: "The agenda was adopted."',
    examples: ['The committee adopted the report without a vote.', 'The resolution was adopted by 120 votes to 5, with 30 abstentions.'],
    coll: ['adopt a resolution', 'adopt the agenda', 'adopted without a vote', 'adopted by consensus'],
    syn: ['approve', 'pass'], ant: ['reject'],
    mistake: 'Do not confuse "adopt" (approve) with "adapt" (change to fit).',
    related: ['resolution', 'consensus'],
  ),
  DipTerm(
    term: 'abstain', pos: 'verb', ipa: '/əbˈsteɪn/', cefr: 'C1', cat: DipCat.un,
    def: 'To choose formally not to vote for or against a proposal.',
    km: 'អនុបវាទ (មិនបោះឆ្នោតគាំទ្រ ឬជំទាស់)',
    context: 'Delegations often "explain their vote" after abstaining.',
    examples: ['Three delegations abstained in the vote.', 'My delegation will abstain, for the reasons I have outlined.'],
    coll: ['abstain in the vote', 'abstain from voting', 'abstention'],
    syn: ['refrain from voting'],
    mistake: 'The noun is "abstention", not "abstainment". Say "abstain in the vote" or "abstain from voting".',
    related: ['resolution', 'veto', 'explanation of vote'],
  ),
  DipTerm(
    term: 'veto', pos: 'noun / verb', ipa: '/ˈviːtəʊ/', cefr: 'C1', cat: DipCat.un,
    def: 'The power to stop a decision on one\'s own; in the Security Council, a negative vote by a permanent member.',
    km: 'សិទ្ធិវេតូ / ការបដិសេធ',
    context: 'Five permanent members of the Security Council hold this power under the UN Charter.',
    examples: ['The draft resolution was vetoed by a permanent member.', 'Some states propose limiting the use of the veto in cases of mass atrocities.'],
    coll: ['use the veto', 'veto a resolution', 'veto power', 'cast a veto'],
    syn: ['block', 'reject'], ant: ['approve'],
    mistake: 'Plural noun "vetoes"; past tense "vetoed".',
    related: ['Security Council', 'resolution', 'abstain'],
  ),
  DipTerm(
    term: 'mandate', pos: 'noun', ipa: '/ˈmændeɪt/', cefr: 'C1', cat: DipCat.un,
    def: 'The official authority and tasks given to a mission, body or person.',
    km: 'អាណត្តិ',
    context: 'Peacekeeping missions and special rapporteurs operate under a mandate that is regularly renewed.',
    examples: ['The Council extended the mission\'s mandate for another twelve months.', 'This issue falls outside the committee\'s mandate.'],
    coll: ['renew a mandate', 'extend the mandate', 'within the mandate', 'mandate of the mission'],
    syn: ['authority', 'remit'],
    mistake: 'Something is "within" or "outside" a mandate, not "in" or "out of" it.',
    related: ['peacekeeping', 'Security Council', 'envoy'],
  ),
  DipTerm(
    term: 'peacekeeping', pos: 'noun', ipa: '/ˈpiːskiːpɪŋ/', cefr: 'B2', cat: DipCat.un,
    def: 'The work of international forces that help maintain peace and support agreements in conflict areas.',
    km: 'ប្រតិបត្តិការរក្សាសន្តិភាព',
    context: 'Cambodia contributes personnel to UN peacekeeping operations.',
    examples: ['The country has deployed engineers to peacekeeping operations in Africa.', 'Peacekeeping missions depend on the consent of the host state.'],
    coll: ['peacekeeping operation', 'peacekeeping mission', 'peacekeepers', 'troop-contributing country'],
    syn: ['peace operations'],
    mistake: 'Written as one word. A person is a "peacekeeper".',
    related: ['mandate', 'humanitarian', 'ceasefire'],
  ),
  DipTerm(
    term: 'Member State', pos: 'noun', ipa: '/ˈmembə steɪt/', cefr: 'B2', cat: DipCat.un,
    def: 'A country that belongs to an international organisation such as the United Nations.',
    km: 'រដ្ឋជាសមាជិក',
    context: 'UN documents usually capitalise "Member States".',
    examples: ['All Member States are invited to submit their views.', 'The report was circulated to Member States last week.'],
    coll: ['Member States of the United Nations', 'non-member state', 'observer state'],
    syn: ['member country'],
    mistake: 'In UN style it is capitalised: "Member States".',
    related: ['General Assembly', 'observer status', 'Secretariat'],
  ),
  DipTerm(
    term: 'General Assembly', pos: 'noun', ipa: '/ˌdʒenrəl əˈsembli/', cefr: 'B2', cat: DipCat.un,
    def: 'The main body of the United Nations in which every Member State has one vote.',
    km: 'មហាសន្និបាតអង្គការសហប្រជាជាតិ',
    context: 'Its annual high-level general debate takes place in New York each September.',
    examples: ['The General Assembly adopted the resolution by a large majority.', 'The Prime Minister addressed the General Assembly during the general debate.'],
    coll: ['address the General Assembly', 'General Assembly resolution', 'general debate'],
    syn: ['UNGA'],
    mistake: 'Use "the" and capitals: "the General Assembly".',
    related: ['Security Council', 'resolution', 'Member State'],
  ),
  DipTerm(
    term: 'Security Council', pos: 'noun', ipa: '/sɪˈkjʊərəti ˌkaʊnsl/', cefr: 'B2', cat: DipCat.un,
    def: 'The UN body with primary responsibility for international peace and security, with 15 members.',
    km: 'ក្រុមប្រឹក្សាសន្តិសុខអង្គការសហប្រជាជាតិ',
    context: 'It has five permanent and ten elected members; elected members serve two-year terms.',
    examples: ['The Security Council held an emergency meeting on the crisis.', 'The country is seeking a non-permanent seat on the Security Council.'],
    coll: ['permanent member', 'non-permanent member', 'Council presidency', 'Security Council reform'],
    syn: ['UNSC'],
    mistake: 'Spell "Council" (a body), not "Counsel" (advice or a lawyer).',
    related: ['veto', 'mandate', 'General Assembly'],
  ),
  DipTerm(
    term: 'humanitarian', pos: 'adjective', ipa: '/hjuːˌmænɪˈteəriən/', cefr: 'B2', cat: DipCat.un,
    def: 'Concerned with saving lives and reducing suffering, especially in crises.',
    km: 'មនុស្សធម៌',
    context: 'Humanitarian action is based on the principles of humanity, neutrality, impartiality and independence.',
    examples: ['The agencies called for safe and unhindered humanitarian access.', 'The government pledged additional humanitarian assistance.'],
    coll: ['humanitarian access', 'humanitarian assistance', 'humanitarian crisis', 'humanitarian law'],
    syn: ['charitable', 'relief'],
    mistake: 'Do not use "humanitarian" to mean "human": "a human error", not "a humanitarian error".',
    related: ['peacekeeping', 'mandate', 'Sustainable Development Goals'],
  ),
  DipTerm(
    term: 'Sustainable Development Goals', pos: 'noun (plural)', ipa: '/səˌsteɪnəbl dɪˈveləpmənt ɡəʊlz/', cefr: 'B2', cat: DipCat.un,
    def: 'The 17 global goals adopted by UN Member States in 2015 as part of the 2030 Agenda.',
    km: 'គោលដៅអភិវឌ្ឍន៍ប្រកបដោយចីរភាព (SDGs)',
    context: 'Countries report their progress in voluntary national reviews.',
    examples: ['The plan aligns national priorities with the Sustainable Development Goals.', 'Progress towards the SDGs has been uneven across regions.'],
    coll: ['achieve the SDGs', 'the 2030 Agenda', 'voluntary national review'],
    syn: ['SDGs', 'Global Goals'],
    mistake: 'Say "progress towards the SDGs", not "progress of the SDGs".',
    related: ['implementation', 'humanitarian', 'Member State'],
  ),

  // ------------------------------------------------------------ geopolitics
  DipTerm(
    term: 'geopolitics', pos: 'noun', ipa: '/ˌdʒiːəʊˈpɒlətɪks/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'The study of how geography, resources and power shape relations between states.',
    km: 'ភូមិសាស្ត្រនយោបាយ',
    context: 'Used in analysis of regional rivalries, trade routes and alliances.',
    examples: ['The region\'s geopolitics are shaped by its access to key shipping lanes.', 'Energy has become central to European geopolitics.'],
    coll: ['regional geopolitics', 'geopolitical tensions', 'geopolitical risk'],
    syn: ['power politics'],
    mistake: 'Usually takes a singular verb as a field ("geopolitics is"), but a plural verb when meaning a situation ("the region\'s geopolitics are").',
    related: ['balance of power', 'sphere of influence', 'multipolar'],
  ),
  DipTerm(
    term: 'balance of power', pos: 'noun', ipa: '/ˌbæləns əv ˈpaʊə/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'A situation in which no single state or group is strong enough to dominate the others.',
    km: 'តុល្យភាពអំណាច',
    context: 'A classic concept in international relations theory.',
    examples: ['Some analysts argue that the regional balance of power is shifting.', 'Alliances were formed to preserve the balance of power.'],
    coll: ['shift in the balance of power', 'maintain the balance of power'],
    syn: ['equilibrium'], ant: ['hegemony', 'dominance'],
    mistake: 'Use "the balance of power", not "the power balance" in formal analysis.',
    related: ['hegemony', 'multipolar', 'deterrence'],
  ),
  DipTerm(
    term: 'hegemony', pos: 'noun', ipa: '/hɪˈɡeməni/', cefr: 'C2', cat: DipCat.geopolitics,
    def: 'Leadership or dominance of one state or group over others.',
    km: 'អនុត្តរភាព / ឥទ្ធិពលគ្របដណ្តប់',
    context: 'Often used critically; neutral analysis may prefer "leading role" or "primacy".',
    examples: ['Scholars debate whether regional hegemony is still possible today.', 'The speech warned against any attempt at hegemony.'],
    coll: ['regional hegemony', 'global hegemony', 'hegemonic power'],
    syn: ['dominance', 'primacy'], ant: ['balance of power'],
    mistake: 'British pronunciation can be /hɪˈɡeməni/ or /hɪˈdʒeməni/; both are accepted.',
    related: ['balance of power', 'sphere of influence'],
  ),
  DipTerm(
    term: 'sphere of influence', pos: 'noun', ipa: '/ˌsfɪər əv ˈɪnfluəns/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'An area where one country has strong political, economic or military influence.',
    km: 'ដែនឥទ្ធិពល',
    context: 'Often appears in historical analysis and in debates about great-power competition.',
    examples: ['Smaller states resist being treated as part of anyone\'s sphere of influence.', 'The treaty divided the region into spheres of influence.'],
    coll: ['within its sphere of influence', 'carve out a sphere of influence'],
    syn: ['zone of influence'],
    mistake: 'Plural is "spheres of influence".',
    related: ['hegemony', 'geopolitics'],
  ),
  DipTerm(
    term: 'sanctions', pos: 'noun (plural)', ipa: '/ˈsæŋkʃnz/', cefr: 'B2', cat: DipCat.geopolitics,
    def: 'Penalties such as trade restrictions or asset freezes used to pressure a state, group or person.',
    km: 'ទណ្ឌកម្ម',
    context: 'Can be imposed by the Security Council or by individual states and regional groups.',
    examples: ['The Council imposed targeted sanctions on several individuals.', 'Experts disagree on whether broad sanctions change government behaviour.'],
    coll: ['impose sanctions', 'lift sanctions', 'targeted sanctions', 'sanctions regime'],
    syn: ['penalties', 'restrictions'],
    mistake: 'You "impose sanctions on" a country, not "to" a country.',
    related: ['deterrence', 'Security Council', 'export controls'],
  ),
  DipTerm(
    term: 'deterrence', pos: 'noun', ipa: '/dɪˈterəns/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'Preventing an action by making the other side fear the consequences.',
    km: 'ការបង្ការទប់ស្កាត់',
    context: 'A key concept in security and defence policy.',
    examples: ['The alliance relies on deterrence to prevent aggression.', 'Critics argue that deterrence can increase the risk of an arms race.'],
    coll: ['nuclear deterrence', 'credible deterrence', 'deterrence strategy'],
    syn: ['dissuasion'],
    mistake: 'Double "r": deterrence. The verb is "deter" (deterred, deterring).',
    related: ['balance of power', 'sanctions'],
  ),
  DipTerm(
    term: 'multipolar', pos: 'adjective', ipa: '/ˌmʌltiˈpəʊlə/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'Describing a world in which power is shared among several major states or blocs.',
    km: 'ពហុប៉ូល',
    context: 'Contrasted with "unipolar" (one dominant power) and "bipolar" (two).',
    examples: ['Many speakers describe the emerging order as multipolar.', 'A multipolar world may require new forms of cooperation.'],
    coll: ['multipolar world', 'multipolar order', 'multipolarity'],
    syn: ['polycentric'], ant: ['unipolar', 'bipolar'],
    mistake: 'In international relations "bipolar" means two powers, not the medical meaning.',
    related: ['balance of power', 'geopolitics'],
  ),
  DipTerm(
    term: 'soft power', pos: 'noun', ipa: '/ˌsɒft ˈpaʊə/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'The ability to influence others through attraction, such as culture, values and education, rather than force.',
    km: 'អំណាចទន់',
    context: 'Scholarships, cultural centres and media are common soft-power tools.',
    examples: ['Educational exchanges are an important source of soft power.', 'The country has invested heavily in its soft power abroad.'],
    coll: ['soft-power tools', 'project soft power'],
    syn: ['influence', 'attraction'], ant: ['hard power'],
    mistake: 'Hyphenate when used before a noun: "a soft-power strategy".',
    related: ['public diplomacy', 'hard power'],
  ),
  DipTerm(
    term: 'territorial integrity', pos: 'noun', ipa: '/ˌterəˈtɔːriəl ɪnˈteɡrəti/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'The principle that a state\'s borders and territory should not be violated.',
    km: 'បូរណភាពទឹកដី',
    context: 'Usually appears alongside "sovereignty" in statements and agreements.',
    examples: ['The communiqué reaffirmed respect for the sovereignty and territorial integrity of all states.', 'Any violation of territorial integrity would breach international law.'],
    coll: ['respect territorial integrity', 'sovereignty and territorial integrity'],
    syn: ['inviolability of borders'],
    mistake: 'Always "territorial integrity", not "territory integrity".',
    related: ['sovereignty', 'self-determination', 'non-interference'],
  ),
  DipTerm(
    term: 'self-determination', pos: 'noun', ipa: '/ˌself dɪˌtɜːmɪˈneɪʃn/', cefr: 'C1', cat: DipCat.geopolitics,
    def: 'The right of a people to choose their own political status and form of government.',
    km: 'សិទ្ធិសម្រេចវាសនាខ្លួនឯង',
    context: 'A principle in the UN Charter; its relationship with territorial integrity is often debated.',
    examples: ['The right to self-determination is recognised in international law.', 'Scholars disagree on how self-determination applies in practice.'],
    coll: ['right to self-determination', 'right of self-determination'],
    syn: ['autonomy', 'independence'],
    mistake: 'Hyphenated: self-determination.',
    related: ['sovereignty', 'territorial integrity'],
  ),

  // ------------------------------------------------------------ trade
  DipTerm(
    term: 'tariff', pos: 'noun', ipa: '/ˈtærɪf/', cefr: 'B2', cat: DipCat.trade,
    def: 'A tax charged on goods when they are imported (or sometimes exported).',
    km: 'ពន្ធគយ',
    context: 'Trade agreements often schedule tariff reductions over several years.',
    examples: ['The agreement will eliminate tariffs on most agricultural products.', 'Higher tariffs could raise prices for consumers.'],
    coll: ['impose tariffs', 'reduce tariffs', 'tariff barriers', 'tariff schedule'],
    syn: ['customs duty', 'import duty'],
    mistake: 'One "r", two "f"s: tariff. Tariffs are imposed "on" goods.',
    related: ['non-tariff barrier', 'most-favoured-nation treatment', 'free trade agreement'],
  ),
  DipTerm(
    term: 'non-tariff barrier', pos: 'noun', ipa: '/ˌnɒn ˈtærɪf ˌbæriə/', cefr: 'C1', cat: DipCat.trade,
    def: 'A restriction on trade that is not a tax, such as quotas, licensing rules or technical standards.',
    km: 'របាំងពាណិជ្ជកម្មមិនមែនពន្ធគយ',
    context: 'Often the hardest part of trade negotiations after tariffs are cut.',
    examples: ['Exporters say non-tariff barriers now matter more than tariffs.', 'The two sides agreed to work on reducing non-tariff barriers.'],
    coll: ['remove non-tariff barriers', 'technical barriers to trade'],
    syn: ['NTB', 'non-tariff measure'],
    mistake: 'Write "non-tariff" with a hyphen.',
    related: ['tariff', 'rules of origin', 'standards'],
  ),
  DipTerm(
    term: 'most-favoured-nation treatment', pos: 'noun', ipa: '/ˌməʊst ˌfeɪvəd ˈneɪʃn ˌtriːtmənt/', cefr: 'C2', cat: DipCat.trade,
    def: 'The principle that a trade advantage given to one WTO member must be given to all members.',
    km: 'គោលការណ៍អនុគ្រោះប្រទេសអនុគ្រោះបំផុត (MFN)',
    context: 'A core principle of the WTO system, with exceptions such as free trade agreements.',
    examples: ['MFN treatment means members cannot normally discriminate between trading partners.', 'The country applies MFN tariffs to imports from all WTO members.'],
    coll: ['MFN treatment', 'MFN tariff', 'MFN principle'],
    syn: ['MFN', 'non-discrimination'],
    mistake: 'British spelling is "favoured". Despite the name, it means equal treatment, not special treatment.',
    related: ['tariff', 'free trade agreement', 'dispute settlement'],
  ),
  DipTerm(
    term: 'free trade agreement', pos: 'noun', ipa: '/ˌfriː ˈtreɪd əˌɡriːmənt/', cefr: 'B2', cat: DipCat.trade,
    def: 'An agreement between countries to remove or reduce trade barriers between them.',
    km: 'កិច្ចព្រមព្រៀងពាណិជ្ជកម្មសេរី',
    context: 'Negotiated in chapters such as goods, services, investment and rules of origin.',
    examples: ['The two countries signed a free trade agreement last year.', 'The free trade agreement includes a chapter on e-commerce.'],
    coll: ['sign an FTA', 'negotiate an FTA', 'enter into force'],
    syn: ['FTA', 'trade deal'],
    mistake: 'Agreements "enter into force", they do not "start to be effective".',
    related: ['tariff', 'rules of origin', 'economic diplomacy'],
  ),
  DipTerm(
    term: 'rules of origin', pos: 'noun (plural)', ipa: '/ˌruːlz əv ˈɒrɪdʒɪn/', cefr: 'C1', cat: DipCat.trade,
    def: 'The criteria used to decide which country a product comes from, for tariff purposes.',
    km: 'វិធានប្រភពដើមទំនិញ',
    context: 'They decide whether a product qualifies for lower tariffs under a trade agreement.',
    examples: ['Strict rules of origin can make it hard for firms to benefit from the agreement.', 'Garments must meet the rules of origin to enter duty-free.'],
    coll: ['preferential rules of origin', 'certificate of origin', 'meet the rules of origin'],
    syn: ['origin criteria'],
    mistake: 'Always plural: "rules of origin".',
    related: ['free trade agreement', 'tariff', 'supply chain'],
  ),
  DipTerm(
    term: 'dispute settlement', pos: 'noun', ipa: '/dɪˈspjuːt ˌsetlmənt/', cefr: 'C1', cat: DipCat.trade,
    def: 'A formal process for resolving disagreements between parties, for example between WTO members.',
    km: 'ការដោះស្រាយវិវាទ',
    context: 'Trade agreements include dispute settlement chapters; the WTO has its own system.',
    examples: ['The case was referred to dispute settlement.', 'Reform of the dispute settlement system remains under discussion.'],
    coll: ['dispute settlement mechanism', 'dispute settlement body', 'file a dispute'],
    syn: ['dispute resolution'],
    mistake: 'Stress is on the second syllable of "dispute": dis-PUTE.',
    related: ['most-favoured-nation treatment', 'arbitration'],
  ),
  DipTerm(
    term: 'trade deficit', pos: 'noun', ipa: '/ˈtreɪd ˌdefɪsɪt/', cefr: 'B2', cat: DipCat.trade,
    def: 'The amount by which the value of a country\'s imports is greater than its exports.',
    km: 'ឱនភាពពាណិជ្ជកម្ម',
    context: 'Often discussed in bilateral trade relations and economic speeches.',
    examples: ['The country recorded a trade deficit for the third consecutive year.', 'Economists caution against focusing only on bilateral trade deficits.'],
    coll: ['run a trade deficit', 'widen/narrow a deficit'],
    syn: ['trade gap'], ant: ['trade surplus'],
    mistake: 'You "run" or "record" a deficit, not "make" a deficit.',
    related: ['trade surplus', 'balance of payments'],
  ),
  DipTerm(
    term: 'economic diplomacy', pos: 'noun', ipa: '/ˌiːkəˌnɒmɪk dɪˈpləʊməsi/', cefr: 'C1', cat: DipCat.trade,
    def: 'Using diplomacy to promote a country\'s trade, investment and economic interests.',
    km: 'ការទូតសេដ្ឋកិច្ច',
    context: 'Embassies support exporters, attract investment and negotiate economic agreements.',
    examples: ['Economic diplomacy is a priority for the Ministry of Foreign Affairs.', 'The embassy organised a business forum as part of its economic diplomacy.'],
    coll: ['pursue economic diplomacy', 'economic diplomacy strategy'],
    syn: ['commercial diplomacy'],
    mistake: 'Stress: di-PLO-ma-cy (second syllable).',
    related: ['free trade agreement', 'investment', 'supply chain'],
  ),
  DipTerm(
    term: 'supply chain', pos: 'noun', ipa: '/səˈplaɪ ˌtʃeɪn/', cefr: 'B2', cat: DipCat.trade,
    def: 'The network of producers and steps involved in making and delivering a product.',
    km: 'ខ្សែសង្វាក់ផ្គត់ផ្គង់',
    context: 'Resilience and diversification of supply chains are frequent policy topics.',
    examples: ['The pandemic exposed weaknesses in global supply chains.', 'Governments are trying to diversify supply chains for critical minerals.'],
    coll: ['global supply chains', 'supply-chain resilience', 'disrupt supply chains'],
    syn: ['value chain'],
    mistake: 'Hyphenate before a noun: "supply-chain risks".',
    related: ['rules of origin', 'economic diplomacy'],
  ),
  DipTerm(
    term: 'anti-dumping duty', pos: 'noun', ipa: '/ˌænti ˈdʌmpɪŋ ˌdjuːti/', cefr: 'C2', cat: DipCat.trade,
    def: 'An extra import tax on goods sold abroad below their normal price, to protect local producers.',
    km: 'ពន្ធប្រឆាំងការលក់ទំនិញក្រោមតម្លៃធម្មតា (anti-dumping)',
    context: 'Imposed after an investigation finds dumping that harms a domestic industry.',
    examples: ['The ministry imposed anti-dumping duties on imported steel.', 'The exporter challenged the anti-dumping duty at the WTO.'],
    coll: ['impose anti-dumping duties', 'anti-dumping investigation'],
    syn: ['anti-dumping measure'],
    mistake: 'British pronunciation of "duty" is /ˈdjuːti/.',
    related: ['tariff', 'dispute settlement'],
  ),

  // ------------------------------------------------------------ policy
  DipTerm(
    term: 'policy brief', pos: 'noun', ipa: '/ˈpɒləsi ˌbriːf/', cefr: 'B2', cat: DipCat.policy,
    def: 'A short document that explains an issue and recommends actions to decision-makers.',
    km: 'សេចក្តីសង្ខេបគោលនយោបាយ',
    context: 'Usually 1-4 pages: summary, background, options, recommendations.',
    examples: ['The institute published a policy brief on regional water security.', 'Keep your policy brief focused on two or three clear recommendations.'],
    coll: ['write a policy brief', 'policy paper', 'briefing note'],
    syn: ['briefing note', 'policy memo'],
    mistake: 'A "brief" is the document; "briefing" is usually the meeting or oral update.',
    related: ['recommendation', 'stakeholder', 'evidence-based'],
  ),
  DipTerm(
    term: 'stakeholder', pos: 'noun', ipa: '/ˈsteɪkhəʊldə/', cefr: 'B2', cat: DipCat.policy,
    def: 'A person or group affected by, or with an interest in, a decision or project.',
    km: 'អ្នកពាក់ព័ន្ធ',
    context: 'Policy work requires consulting stakeholders such as ministries, businesses and communities.',
    examples: ['The ministry consulted a wide range of stakeholders.', 'Local communities are key stakeholders in the project.'],
    coll: ['key stakeholders', 'stakeholder consultation', 'engage stakeholders'],
    syn: ['interested party'],
    mistake: 'One word: stakeholder.',
    related: ['policy brief', 'implementation'],
  ),
  DipTerm(
    term: 'evidence-based', pos: 'adjective', ipa: '/ˈevɪdəns ˌbeɪst/', cefr: 'C1', cat: DipCat.policy,
    def: 'Based on careful research and reliable data rather than opinion.',
    km: 'ផ្អែកលើភស្តុតាង',
    context: 'A standard expectation for policy recommendations.',
    examples: ['The report calls for evidence-based policies on migration.', 'Our recommendations are evidence-based and costed.'],
    coll: ['evidence-based policy', 'evidence-based approach'],
    syn: ['data-driven', 'research-based'],
    mistake: '"Evidence" is uncountable: "the evidence shows", not "the evidences show".',
    related: ['policy brief', 'recommendation'],
  ),
  DipTerm(
    term: 'implementation', pos: 'noun', ipa: '/ˌɪmplɪmenˈteɪʃn/', cefr: 'B2', cat: DipCat.policy,
    def: 'The process of putting a decision, plan or agreement into effect.',
    km: 'ការអនុវត្ត',
    context: 'Statements often stress "full and effective implementation" of agreements.',
    examples: ['The success of the agreement depends on its implementation.', 'A working group will monitor implementation.'],
    coll: ['full implementation', 'effective implementation', 'implementation plan', 'monitor implementation'],
    syn: ['execution', 'enforcement'],
    mistake: 'You implement a plan; you do not "implement on" a plan.',
    related: ['stakeholder', 'Sustainable Development Goals', 'mandate'],
  ),
  DipTerm(
    term: 'recommendation', pos: 'noun', ipa: '/ˌrekəmenˈdeɪʃn/', cefr: 'B2', cat: DipCat.policy,
    def: 'A suggestion about the best action to take, especially in an official report.',
    km: 'អនុសាសន៍',
    context: 'Good policy recommendations are specific, feasible and say who should act.',
    examples: ['The report makes five recommendations to the government.', 'We recommend that the ministry establish a task force.'],
    coll: ['make a recommendation', 'key recommendations', 'implement recommendations'],
    syn: ['proposal', 'suggestion'],
    mistake: 'Use "recommend that someone do", not "recommend someone to do" in formal British writing.',
    related: ['policy brief', 'evidence-based'],
  ),
];

/// Negotiation and speaking simulator scenarios.
class SimScenario {
  const SimScenario(this.title, this.topicId, this.setting, this.yourRole, this.partner, this.icon);
  final String title;
  final String topicId;
  final String setting;
  final String yourRole;
  final String partner;
  final IconData icon;

  String get brief => '$title. Setting: $setting The learner plays: $yourRole. You play: $partner.';
}

const simScenarios = [
  SimScenario('UN committee meeting', 'un', 'A committee is discussing a draft resolution on climate adaptation for small states.', 'your country\'s delegate, who supports the draft but wants stronger language on finance', 'the Chair and other delegates who raise objections', Icons.groups_rounded),
  SimScenario('Bilateral meeting', 'diplomatic', 'Two foreign ministries meet to prepare a state visit and a joint statement.', 'the head of your delegation', 'the head of the partner country\'s delegation', Icons.handshake_rounded),
  SimScenario('Trade negotiation', 'trade', 'Negotiators discuss tariff cuts on agricultural goods and rules of origin for garments.', 'your country\'s chief trade negotiator', 'the partner country\'s negotiator, who wants faster market access for its exports', Icons.directions_boat_rounded),
  SimScenario('Press conference', 'diplomatic', 'After a summit, journalists ask about outcomes, disagreements and next steps.', 'the ministry spokesperson', 'journalists asking polite but probing questions', Icons.mic_external_on_rounded),
  SimScenario('Policy briefing', 'policy', 'You brief a senior official on options for regional water cooperation.', 'a policy officer giving a 3-minute briefing', 'a senior official who asks for evidence, costs and risks', Icons.description_rounded),
  SimScenario('Diplomatic reception', 'diplomatic', 'An evening reception at an embassy for national day.', 'a young diplomat making contacts', 'guests including an ambassador, a business leader and a journalist (change naturally)', Icons.wine_bar_rounded),
  SimScenario('Crisis discussion', 'dip_negotiation', 'Neighbouring states meet urgently after a border incident to prevent escalation.', 'your country\'s representative seeking de-escalation', 'the other side\'s representative, who is cautious and demands guarantees', Icons.crisis_alert_rounded),
];

/// Topics for the Geopolitics & International Affairs Research Lab.
const labTopics = [
  ('Water security in the Mekong basin', DipCat.geopolitics),
  ('ASEAN centrality and great-power competition', DipCat.geopolitics),
  ('Reform of the UN Security Council', DipCat.un),
  ('UN peacekeeping: mandates and consent', DipCat.un),
  ('Climate finance for vulnerable countries', DipCat.un),
  ('The WTO dispute settlement system', DipCat.trade),
  ('Critical minerals and supply-chain security', DipCat.trade),
  ('Food security and export restrictions', DipCat.trade),
  ('Digital trade and data rules', DipCat.trade),
  ('Maritime law and freedom of navigation', DipCat.geopolitics),
  ('Sanctions as a foreign-policy tool', DipCat.geopolitics),
  ('Soft power and educational exchange', DipCat.diplomacy),
];

/// Writing tasks for Diplomatic Writing & Policy Briefs.
const briefKinds = [
  ('brief', 'Policy brief', 'Summary, background, options and 2-3 recommendations (250-400 words).'),
  ('statement', 'Statement or speech', 'A short formal statement for a meeting (150-300 words).'),
  ('letter', 'Formal diplomatic letter', 'A courteous official letter to a counterpart (150-250 words).'),
  ('summary', 'Meeting summary', 'A neutral record of a meeting: participants, points raised, outcomes (150-250 words).'),
  ('note', 'Note Verbale', 'A formal third-person note between an embassy and a ministry (120-250 words).'),
];

/// Structure guide shown with each writing type.
const briefStructure = {
  'brief': [
    ('Title and summary', 'One clear title; 2-3 sentences with the issue and your main recommendation.'),
    ('Background', 'The facts the reader needs, with sources where possible.'),
    ('Options', '2-3 realistic options with benefits, costs and risks.'),
    ('Recommendations', 'Specific actions: who should do what, and by when.'),
  ],
  'statement': [
    ('Opening', '"Thank you, Chair." Thank the organisers; align with group statements if relevant.'),
    ('Position', 'Your country\'s view, with two or three reasons.'),
    ('Commitments or proposals', 'What your country has done or proposes.'),
    ('Closing', '"I thank you." A short concluding sentence.'),
  ],
  'letter': [
    ('Salutation', '"Excellency," or "Dear Minister,".'),
    ('Purpose', 'State why you are writing in the first paragraph.'),
    ('Details', 'Proposals, dates, contacts.'),
    ('Courteous close', '"Please accept, Excellency, the assurances of my highest consideration."'),
  ],
  'summary': [
    ('Heading', 'Meeting, date, place, participants.'),
    ('Points raised', 'Neutral, in reported speech: "The delegation of X noted that…"'),
    ('Outcomes', 'Decisions, agreed actions and follow-up dates.'),
  ],
  'note': [
    ('Reference number', 'e.g. "No. 123/2026" at the top.'),
    ('Opening formula', '"The Embassy of the Kingdom of Cambodia presents its compliments to the Ministry of Foreign Affairs of [country] and has the honour to…"'),
    ('Body', 'Third person throughout: "The Embassy would be grateful if the Ministry could…". Never use I, we or you.'),
    ('Closing formula', '"The Embassy of the Kingdom of Cambodia avails itself of this opportunity to renew to the Ministry of Foreign Affairs the assurances of its highest consideration."'),
    ('Place, date and seal', '"[City], [date]". A note verbale is initialled and stamped with the official seal, not signed.'),
  ],
};

const briefPrompts = {
  'brief': [
    'Write a policy brief for your Ministry on how to strengthen regional cooperation on Mekong water management.',
    'Write a policy brief recommending how a small country can benefit from new free trade agreements.',
    'Write a policy brief on preparing young diplomats for multilateral negotiations.',
    'Write a policy brief on reducing non-tariff barriers for agricultural exports.',
    'Write a policy brief on climate adaptation finance for vulnerable communities.',
  ],
  'statement': [
    'Write your delegation\'s statement at a UN meeting on the Sustainable Development Goals.',
    'Write a statement welcoming a peace agreement and offering support for implementation.',
    'Write an explanation of vote after your delegation abstained on a draft resolution.',
    'Write opening remarks for a regional conference on digital trade.',
  ],
  'letter': [
    'Write to a counterpart ministry proposing bilateral consultations next month.',
    'Write to an international organisation thanking it for technical assistance and proposing next steps.',
    'Write a letter of congratulation to a new ambassador on presenting credentials.',
  ],
  'note': [
    'Write a note verbale from your Embassy to the host Ministry of Foreign Affairs requesting a meeting for a visiting delegation.',
    'Write a note verbale informing the Ministry of the arrival of a new diplomat at your Embassy.',
    'Write a note verbale requesting visas for an official delegation attending a regional conference.',
    'Write a note verbale from your Ministry to an embassy thanking it for humanitarian assistance after floods.',
    'Write a note verbale proposing dates for bilateral consultations on trade cooperation.',
  ],
  'summary': [
    'Summarise a bilateral meeting on education cooperation (invent reasonable details).',
    'Summarise a working-group meeting on trade facilitation (invent reasonable details).',
    'Summarise a briefing on regional security for colleagues who could not attend.',
  ],
};
