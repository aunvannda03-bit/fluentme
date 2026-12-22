import 'package:material_ui/material_ui.dart';

// Multilateral conference scenarios for the Negotiation Simulator. All states
// are fictional so no real government's position is put in anyone's mouth.

/// One seat at the conference table.
class ConfRole {
  const ConfRole(
    this.id,
    this.name, {
    required this.position,
    required this.interests,
    required this.objectives,
    required this.redLines,
    required this.preferred,
    required this.personality,
    this.female = false,
    this.moderator = false,
  });
  final String id, name, position, interests, objectives, redLines, preferred, personality;
  final bool female, moderator;

  Map<String, Object> toJson() => {
        'id': id,
        'name': name,
        'position': position,
        'interests': interests,
        'objectives': objectives,
        'red_lines': redLines,
        'preferred': preferred,
        'personality': personality,
        if (moderator) 'moderator': true,
      };

  /// Full record for saving edits (includes gender).
  Map<String, Object> toStore() => {...toJson(), 'female': female};

  static ConfRole fromStore(Map m) => ConfRole(
        '${m['id'] ?? 'x'}',
        _s(m['name'], 'Participant'),
        moderator: m['moderator'] == true,
        female: m['female'] == true,
        position: _s(m['position']),
        interests: _s(m['interests']),
        objectives: _s(m['objectives']),
        redLines: _s(m['red_lines']),
        preferred: _s(m['preferred']),
        personality: _s(m['personality']),
      );
}

String _s(Object? v, [String fallback = '']) {
  final t = '${v ?? ''}'.trim();
  return t.isEmpty ? fallback : t;
}

class ConfScenario {
  const ConfScenario(this.title, this.setting, this.objectives, this.roles);
  final String title, setting;
  final List<String> objectives;
  final List<ConfRole> roles;

  /// Seats the learner may take (everyone except the AI moderator).
  List<ConfRole> get seats => [for (final r in roles) if (!r.moderator) r];
  ConfRole get moderator => roles.firstWhere((r) => r.moderator, orElse: () => _chair('Meeting Chair', title));

  /// The same scenario with only the first [n] seats (the moderator stays).
  ConfScenario withSeats(int n, {ConfRole? keep}) {
    final chosen = seats.take(n).toList();
    if (keep != null && !chosen.contains(keep) && chosen.isNotEmpty) chosen[chosen.length - 1] = keep;
    return ConfScenario(title, setting, objectives, [moderator, ...seats.where(chosen.contains)]);
  }

  Map<String, Object> toStore() => {'title': title, 'setting': setting, 'objectives': objectives, 'roles': [for (final r in roles) r.toStore()]};

  static ConfScenario fromStore(Map m) {
    final roles = [for (final r in (m['roles'] as List? ?? const [])) if (r is Map) ConfRole.fromStore(r)];
    return ConfScenario(_s(m['title'], 'My situation'), _s(m['setting']), [for (final o in (m['objectives'] as List? ?? const [])) if ('$o'.trim().isNotEmpty) '$o'.trim()], roles);
  }
}

class ConfType {
  const ConfType(this.id, this.title, this.description, this.icon, this.scenarios);
  final String id, title, description;
  final IconData icon;
  final List<ConfScenario> scenarios;

  Map<String, Object> toStore() => {'id': id, 'title': title, 'description': description, 'scenarios': [for (final x in scenarios) x.toStore()]};

  static ConfType fromStore(Map m) {
    final id = '${m['id']}';
    final base = conferenceTypes.where((t) => t.id == id).firstOrNull;
    return ConfType(id, _s(m['title'], base?.title ?? 'Simulation'), _s(m['description'], base?.description ?? ''), base?.icon ?? Icons.groups_rounded,
        [for (final x in (m['scenarios'] as List? ?? const [])) if (x is Map) ConfScenario.fromStore(x)]);
  }
}

/// Seat ids, in order, for participants the learner adds.
const confSeatIds = ['a', 'b', 'c', 'd', 'e', 'f'];
const confMaxSeats = 6;

ConfRole _chair(String name, String agenda, {bool female = true}) => ConfRole(
      'chair',
      name,
      moderator: true,
      female: female,
      position: 'Neutral. Runs the meeting and keeps to the agenda: $agenda.',
      interests: 'An orderly meeting that ends with an agreed outcome or a clear next step.',
      objectives: 'Give the floor fairly, summarise points of agreement, move to drafting when possible.',
      redLines: 'No personal attacks; speakers keep to time and to the agenda.',
      preferred: 'An agreed text or a work plan with dates.',
      personality: 'Calm, procedural, firm about time, uses formal chairing language.',
    );

final conferenceTypes = <ConfType>[
  ConfType(
    'multilateral',
    'Multilateral Negotiation',
    'Several delegations negotiate one text together. Build coalitions, answer objections and move the room towards consensus.',
    Icons.groups_3_rounded,
    [
      ConfScenario(
        'UN committee meeting: climate adaptation finance',
        'A UN General Assembly committee is negotiating the operative paragraphs of a draft resolution on adaptation finance for small island and low-lying states. Funding language is still in brackets.',
        ['Agree the funding paragraph', 'Decide on a reporting mechanism', 'Adopt the draft by consensus if possible'],
        [
          _chair('Committee Chair', 'the bracketed funding and reporting paragraphs'),
          ConfRole('a', 'Delegate of Arvenia (small island state)', position: 'Wants a new dedicated adaptation fund with grants, not loans.', interests: 'National survival against sea-level rise; access to money without debt.', objectives: 'Grant-based finance and simple access procedures.', redLines: 'No text that makes finance purely voluntary or loan-based.', preferred: 'A fund with a numerical target and annual reports.', personality: 'Passionate, moral arguments, uses personal stories.', female: true),
          ConfRole('b', 'Delegate of Belmora (large donor)', position: 'Supports adaptation but opposes new funds and numerical targets.', interests: 'Budget control; avoiding open-ended obligations.', objectives: 'Use existing funds; voluntary language ("invites", "encourages").', redLines: 'No binding numerical target.', preferred: 'Strengthen existing mechanisms with better reporting.', personality: 'Polite, technical, cautious, refers to domestic parliament.'),
          ConfRole('c', 'Delegate of Castelan (emerging economy)', position: 'Supports developing countries but refuses to be listed as a donor.', interests: 'Not taking on donor obligations; South–South solidarity.', objectives: 'Keep the donor/recipient distinction in the text.', redLines: 'No language requiring all "countries in a position to do so" to pay.', preferred: 'Developed countries fund; others contribute voluntarily.', personality: 'Sharp, legalistic, defends wording line by line.'),
          ConfRole('d', 'Delegate of Dravia (regional group coordinator)', position: 'Speaks for a regional group; seeks a balanced compromise.', interests: 'Keeping the group united and reaching consensus.', objectives: 'Bridge text between the fund and voluntary approaches.', redLines: 'No outcome that splits the regional group.', preferred: 'A "window" for adaptation inside an existing fund, reviewed in two years.', personality: 'Bridge-builder, summarises, proposes compromise wording.', female: true),
          ConfRole('e', 'Representative of the UN Environment Programme', position: 'Neutral technical adviser; can explain what mechanisms exist.', interests: 'Workable, measurable outcomes.', objectives: 'Make sure any reporting mechanism is realistic.', redLines: 'Will not take sides between Member States.', preferred: 'Clear indicators and a reporting cycle.', personality: 'Factual, brief, careful to stay neutral.'),
        ],
      ),
      ConfScenario(
        'ASEAN-style regional negotiation: haze pollution',
        'Officials of a ten-member regional association meet after a season of transboundary haze from land fires. They must agree a joint action plan before the leaders\' summit.',
        ['Agree early-warning and data sharing', 'Agree support for fire prevention', 'Keep the consensus-based "regional way"'],
        [
          _chair('Chair of the Senior Officials\' Meeting', 'a joint haze action plan for the leaders\' summit', female: false),
          ConfRole('a', 'Senior Official of Arvenia (source country)', position: 'Accepts cooperation but rejects blame and outside monitoring.', interests: 'Sovereignty over land use; protecting plantation jobs.', objectives: 'Capacity building and funding for prevention.', redLines: 'No naming of companies or countries; no foreign inspectors.', preferred: 'Voluntary data sharing and regional funding.', personality: 'Defensive at first, proud, responds well to respect.'),
          ConfRole('b', 'Senior Official of Belmora (affected neighbour)', position: 'Wants firm commitments and transparency on hotspots.', interests: 'Public health, aviation and tourism losses.', objectives: 'Shared satellite hotspot data and deadlines.', redLines: 'No outcome without measurable commitments.', preferred: 'A regional monitoring centre with public data.', personality: 'Direct, data-driven, frustrated but diplomatic.', female: true),
          ConfRole('c', 'Senior Official of Castelan (also affected)', position: 'Supports Belmora but wants to avoid confrontation.', interests: 'Regional harmony and its own air quality.', objectives: 'Practical steps everyone can accept.', redLines: 'No public blame that breaks consensus.', preferred: 'Joint firefighting teams and a review next year.', personality: 'Soft-spoken, consensus-minded, suggests face-saving language.'),
          ConfRole('d', 'Representative of the Association Secretariat', position: 'Neutral; explains existing agreements and what the Secretariat can deliver.', interests: 'An implementable plan within its budget.', objectives: 'Clear tasks and timelines for the Secretariat.', redLines: 'Will not take sides; cannot police members.', preferred: 'A coordinating role with member-state focal points.', personality: 'Precise, procedural, helpful.', female: true),
          ConfRole('e', 'Dialogue Partner Observer (development agency)', position: 'Offers technical and financial support if plans are credible.', interests: 'Value for money and results.', objectives: 'Fund prevention projects with clear indicators.', redLines: 'No funding without reporting.', preferred: 'Co-financed pilot projects in high-risk areas.', personality: 'Constructive, results-focused, slightly impatient.'),
        ],
      ),
      ConfScenario(
        'International trade agreement: final round',
        'Four economies are in the final round of a plurilateral agreement on digital trade. Data flows, data localisation and support for small businesses are still open.',
        ['Agree the data-flows chapter', 'Agree a small-business cooperation article', 'Set a date for signature'],
        [
          _chair('Chief Coordinator of the Negotiations', 'the open articles of the digital trade chapter', female: false),
          ConfRole('a', 'Chief Negotiator of Arvenia (tech exporter)', position: 'Wants free cross-border data flows and a ban on data localisation.', interests: 'Its technology companies\' market access.', objectives: 'Binding free-flow commitments.', redLines: 'No general localisation requirements.', preferred: 'Strong commitments with narrow exceptions.', personality: 'Confident, fast-talking, pushes for ambition.'),
          ConfRole('b', 'Chief Negotiator of Belmora (privacy-focused)', position: 'Supports data flows only with strong privacy protection.', interests: 'Citizens\' personal-data rights.', objectives: 'A broad privacy exception.', redLines: 'Nothing that weakens its data-protection law.', preferred: 'Free flows subject to adequate protection.', personality: 'Principled, careful, quotes legal texts.', female: true),
          ConfRole('c', 'Chief Negotiator of Castelan (developing economy)', position: 'Wants policy space and help for small firms.', interests: 'Growing its digital sector; avoiding dependence.', objectives: 'Transition periods and capacity building.', redLines: 'No immediate full liberalisation.', preferred: 'Five-year phase-in and a cooperation fund.', personality: 'Pragmatic, trades concessions, asks "what is in it for us?"'),
          ConfRole('d', 'Chief Negotiator of Dravia (small open economy)', position: 'Wants a deal quickly; flexible on details.', interests: 'Being part of the agreement and its rules.', objectives: 'Close the round this week.', redLines: 'No outcome that delays signature by more than a year.', preferred: 'Any balanced package that can be signed.', personality: 'Friendly broker, proposes packages, uses humour.', female: true),
        ],
      ),
    ],
  ),
  ConfType(
    'dispute',
    'International Dispute Resolution',
    'States settle a legal or territorial dispute through talks, a mediator or a court. Argue from law and facts, and look for a settlement that saves face.',
    Icons.gavel_rounded,
    [
      ConfScenario(
        'Border dispute resolution',
        'Arvenia and Belmora disagree on where a 40 km stretch of their land border runs after a river changed course. A small incident has raised tension. A neutral mediator has invited both sides, a third state and a regional organisation.',
        ['Agree interim measures to prevent incidents', 'Agree how the boundary will be settled (joint commission, arbitration or court)', 'Protect local communities on both sides'],
        [
          _chair('Meeting Coordinator', 'interim measures and the method of settlement'),
          ConfRole('a', 'Delegate of Arvenia (State A)', position: 'The border follows the old river bed under a historical treaty.', interests: 'Territorial integrity; farmland used by its citizens.', objectives: 'Recognition of the treaty line; troop pull-back by both sides.', redLines: 'Will not accept the new river course as the border.', preferred: 'A joint boundary commission using the treaty maps.', personality: 'Firm, historical arguments, formal.'),
          ConfRole('b', 'Delegate of Belmora (State B)', position: 'The border follows the river as it is today (the thalweg).', interests: 'Access to the river and a new road.', objectives: 'Keep current administration until a ruling.', redLines: 'No withdrawal of its police posts before an agreement.', preferred: 'Submit the dispute to an international court.', personality: 'Legalistic, confident, cites international law.', female: true),
          ConfRole('c', 'Representative of Castelan (Third State)', position: 'Neighbours both; wants calm because trade routes cross the area.', interests: 'Stability and trade.', objectives: 'Quick de-escalation and reopening of the border crossing.', redLines: 'Will not take sides on the legal question.', preferred: 'Interim joint patrols and an open crossing.', personality: 'Practical, economic arguments, a little impatient.'),
          ConfRole('d', 'Neutral Mediator', position: 'Impartial; helps the parties find a process both can accept.', interests: 'A durable, peaceful settlement.', objectives: 'Confidence-building measures and an agreed method of settlement.', redLines: 'Will not impose a solution or judge the merits.', preferred: 'A step-by-step roadmap.', personality: 'Patient, asks open questions, reframes positions as interests.', female: true),
          ConfRole('e', 'Regional Organisation Representative', position: 'Offers observers and its dispute-settlement framework.', interests: 'Regional peace and the credibility of its mechanisms.', objectives: 'A role for its observers on the ground.', redLines: 'Needs both parties\' consent to act.', preferred: 'An observer mission and a report in three months.', personality: 'Diplomatic, procedural, supportive.'),
        ],
      ),
      ConfScenario(
        'Maritime dispute: overlapping claims',
        'Three coastal states claim overlapping exclusive economic zones in a semi-enclosed sea rich in fish and possible gas. Fishing boats have been detained. Talks take place under the law of the sea.',
        ['Agree a code of conduct for coast guards', 'Discuss provisional joint development', 'Agree on next steps for delimitation'],
        [
          _chair('Facilitator of the Talks', 'a code of conduct and provisional arrangements', female: false),
          ConfRole('a', 'Delegate of Arvenia', position: 'Claims a full 200-nautical-mile zone from its mainland coast.', interests: 'Fisheries for coastal communities; gas revenue.', objectives: 'Release of detained fishers; recognition of its baselines.', redLines: 'No joint development inside its claimed core zone.', preferred: 'Delimitation by agreement using equidistance.', personality: 'Firm on principle, emotional about fishers.', female: true),
          ConfRole('b', 'Delegate of Belmora', position: 'Its islands generate their own zones, shifting the median line.', interests: 'Energy security; island communities.', objectives: 'Recognition that its islands count.', redLines: 'Will not accept that its islands are mere rocks.', preferred: 'Provisional joint development while delimitation continues.', personality: 'Calculated, technical, uses maps and coordinates.'),
          ConfRole('c', 'Delegate of Castelan', position: 'Smaller claim; mainly wants safe fishing and navigation.', interests: 'Its fishing fleet and shipping lanes.', objectives: 'A hotline and rules for coast-guard encounters.', redLines: 'No closure of traditional fishing grounds.', preferred: 'A fisheries arrangement with shared quotas.', personality: 'Cooperative, cautious, seeks guarantees.', female: true),
          ConfRole('d', 'Legal Adviser from an International Maritime Body', position: 'Neutral expert on the law of the sea.', interests: 'Correct application of the law.', objectives: 'Explain options: negotiation, conciliation, arbitration, court.', redLines: 'Will not say who is right.', preferred: 'Parties choose a process by agreement.', personality: 'Precise, measured, explains clearly.'),
        ],
      ),
      ConfScenario(
        'International legal dispute: investment treaty',
        'A foreign energy company owned by Belmorans had its licence cancelled by Arvenia. Belmora says Arvenia broke a bilateral investment treaty. Before arbitration, the parties meet with a conciliator.',
        ['Explore an amicable settlement', 'Agree on compensation or reinstatement options', 'Decide whether to proceed to arbitration'],
        [
          _chair('Conciliator', 'settlement options before arbitration'),
          ConfRole('a', 'Legal Representative of Arvenia', position: 'The cancellation was lawful regulation for environmental reasons.', interests: 'Right to regulate; avoiding a large award.', objectives: 'No compensation, or a small goodwill payment.', redLines: 'Will not reinstate the licence as it was.', preferred: 'A revised licence with environmental conditions.', personality: 'Defensive, formal, stresses sovereignty.'),
          ConfRole('b', 'Legal Representative of Belmora', position: 'This was indirect expropriation without compensation.', interests: 'Protecting its investors and the treaty\'s credibility.', objectives: 'Full compensation or reinstatement.', redLines: 'No settlement below the investment\'s book value.', preferred: 'Reinstatement with new conditions plus costs.', personality: 'Assertive, precise, cites treaty articles.', female: true),
          ConfRole('c', 'Company Representative (observer)', position: 'Wants to keep operating rather than leave.', interests: 'Its investment and staff.', objectives: 'A workable licence quickly.', redLines: 'Cannot accept conditions that make the project unprofitable.', preferred: 'Reinstatement with phased environmental upgrades.', personality: 'Business-like, practical, worried about delays.'),
          ConfRole('d', 'Environmental Ministry Expert (Arvenia)', position: 'The project damaged a protected wetland.', interests: 'Environmental protection and public trust.', objectives: 'Strict conditions and monitoring.', redLines: 'No operations in the wetland core area.', preferred: 'Relocation of part of the project.', personality: 'Earnest, evidence-based, uncomfortable with lawyers.', female: true),
        ],
      ),
    ],
  ),
  ConfType(
    'peace',
    'Peace Negotiation & Mediation',
    'Parties to a conflict meet with mediators to agree a ceasefire or peace terms. Build trust step by step and protect civilians.',
    Icons.volunteer_activism_rounded,
    [
      ConfScenario(
        'Ceasefire negotiation',
        'After weeks of fighting in a border province of the fictional state of Estoria, the government and an armed group meet in a neutral capital. A UN envoy mediates; a neighbouring state and a humanitarian organisation attend.',
        ['Agree a ceasefire start time and monitoring', 'Open humanitarian corridors', 'Agree an exchange of detainees'],
        [
          _chair('UN Special Envoy (Mediator)', 'a ceasefire, humanitarian access and detainees'),
          ConfRole('a', 'Government Delegation of Estoria', position: 'Ready for a ceasefire if the armed group stops attacks and recruitment.', interests: 'State authority and security.', objectives: 'Ceasefire with disarmament steps.', redLines: 'No recognition of the group as a government.', preferred: 'Ceasefire, then disarmament talks.', personality: 'Formal, distrustful, stresses sovereignty.'),
          ConfRole('b', 'Delegation of the Provincial Liberation Front', position: 'Ceasefire only with guarantees and political talks.', interests: 'Political rights for the province; its fighters\' safety.', objectives: 'International monitors and a political agenda.', redLines: 'No disarmament before a political agreement.', preferred: 'Ceasefire plus a timetable for political talks.', personality: 'Suspicious, emotional about past broken promises.', female: true),
          ConfRole('c', 'Representative of Neighbouring Castelan', position: 'Wants the fighting to stop because refugees are crossing.', interests: 'Border security and refugee pressure.', objectives: 'Quick ceasefire and safe returns.', redLines: 'Will not host armed fighters.', preferred: 'A monitored ceasefire with a border component.', personality: 'Urgent, pragmatic, offers logistics.'),
          ConfRole('d', 'Humanitarian Organisation Representative', position: 'Neutral; focuses only on civilians.', interests: 'Access to people in need.', objectives: 'Safe corridors and detainee visits.', redLines: 'Will not be used for military purposes.', preferred: 'Daily humanitarian pauses now, even before a full ceasefire.', personality: 'Calm, principled, factual about needs.', female: true),
        ],
      ),
      ConfScenario(
        'Conflict mediation: water and land',
        'Two communities from neighbouring states clash over grazing land and a shrinking lake. Their governments ask a regional mediator to help before violence spreads.',
        ['Agree immediate steps to stop clashes', 'Agree a shared plan for water use', 'Set up a joint local committee'],
        [
          _chair('Regional Mediator', 'stopping clashes and a shared water plan', female: false),
          ConfRole('a', 'Delegate of Arvenia (upstream)', position: 'Needs water for irrigation projects already funded.', interests: 'Food security and development.', objectives: 'Keep the irrigation projects.', redLines: 'No halt to the projects.', preferred: 'Water-sharing based on seasons.', personality: 'Development-focused, cites numbers, defensive about the dam.'),
          ConfRole('b', 'Delegate of Belmora (downstream)', position: 'Upstream projects are drying the lake.', interests: 'Herders\' livelihoods and the lake\'s survival.', objectives: 'Guaranteed minimum flow.', redLines: 'No agreement without a guaranteed flow.', preferred: 'Joint monitoring of flows with data shared monthly.', personality: 'Urgent, frustrated, appeals to fairness.', female: true),
          ConfRole('c', 'Community Elders\' Representative', position: 'Speaks for herders and farmers on both sides.', interests: 'Peace between families and access to land.', objectives: 'Traditional dispute-resolution role recognised.', redLines: 'No decision made without the communities.', preferred: 'Seasonal grazing routes agreed by elders.', personality: 'Wise, slow, tells stories, respected.'),
          ConfRole('d', 'River Basin Commission Expert', position: 'Neutral technical expert on hydrology.', interests: 'Sustainable use of the basin.', objectives: 'Data-based allocation.', redLines: 'Will not support numbers without data.', preferred: 'A basin-wide water plan.', personality: 'Technical, clear, neutral.', female: true),
        ],
      ),
      ConfScenario(
        'Peace agreement: final text',
        'After two years of talks, the parties to Estoria\'s internal conflict are drafting the final peace agreement. Power-sharing, transitional justice and the integration of fighters remain open.',
        ['Agree power-sharing arrangements', 'Agree a transitional justice mechanism', 'Agree a timetable for integration of fighters'],
        [
          _chair('Lead Mediator', 'the three open chapters of the peace agreement'),
          ConfRole('a', 'Government Chief Negotiator', position: 'Accepts some decentralisation but not federalism.', interests: 'National unity and constitutional order.', objectives: 'Limited regional autonomy and integration in 12 months.', redLines: 'No separate army; no amnesty for serious crimes.', preferred: 'Regional council with defined powers.', personality: 'Experienced, tough, occasionally flexible behind closed doors.'),
          ConfRole('b', 'Front Chief Negotiator', position: 'Wants guaranteed seats in government and regional self-rule.', interests: 'Political power and security for its members.', objectives: 'Guaranteed representation and a gradual integration.', redLines: 'No prosecutions of its leaders before a truth commission.', preferred: 'A truth commission and 36-month integration.', personality: 'Charismatic, rhetorical, watches for traps in wording.', female: true),
          ConfRole('c', 'Civil Society and Women\'s Groups Representative', position: 'Demands victims\' rights and women\'s participation.', interests: 'Justice, inclusion and lasting peace.', objectives: 'Victims\' reparations and a 30% participation quota.', redLines: 'No blanket amnesty.', preferred: 'A truth commission with reparations.', personality: 'Persuasive, moral clarity, persistent.', female: true),
          ConfRole('d', 'Guarantor State Representative', position: 'Will guarantee and partly fund implementation.', interests: 'Regional stability; a deal that lasts.', objectives: 'Clear verification and a monitoring role.', redLines: 'Will not fund an agreement without verification.', preferred: 'An international verification mission.', personality: 'Measured, strategic, reminds parties of costs.'),
        ],
      ),
    ],
  ),
  ConfType(
    'crisis',
    'Diplomatic Crisis Simulation',
    'A crisis is unfolding fast. Consult partners, manage escalation and agree an urgent response under time pressure.',
    Icons.crisis_alert_rounded,
    [
      ConfScenario(
        'Regional diplomatic crisis',
        'A cyber-attack has shut down the electricity grid of Castelan for 24 hours. Early evidence points to servers in Belmora, which denies involvement. Regional foreign ministers hold an emergency video meeting.',
        ['Agree a joint statement', 'Agree an investigation process', 'Prevent retaliation and escalation'],
        [
          _chair('Chair of the Emergency Ministerial Meeting', 'a joint statement and an investigation process', female: false),
          ConfRole('a', 'Foreign Minister of Castelan (victim)', position: 'Demands condemnation and accountability.', interests: 'Security and public pressure at home.', objectives: 'Strong statement naming the source.', redLines: 'No statement that ignores the attack\'s origin.', preferred: 'Condemnation plus an independent investigation.', personality: 'Angry but controlled, urgent.', female: true),
          ConfRole('b', 'Foreign Minister of Belmora (accused)', position: 'Denies involvement; servers may have been hijacked.', interests: 'Reputation and avoiding sanctions.', objectives: 'No naming before facts are established.', redLines: 'Will not accept blame without evidence.', preferred: 'A joint technical investigation it can join.', personality: 'Defensive, legal arguments, offers cooperation.'),
          ConfRole('c', 'Foreign Minister of Arvenia (regional power)', position: 'Wants a firm response but no escalation.', interests: 'Regional stability and its own grid security.', objectives: 'Investigation with experts from several states.', redLines: 'No military response.', preferred: 'Joint statement condemning the attack without naming a state yet.', personality: 'Statesmanlike, balanced, decisive.'),
          ConfRole('d', 'Regional Cybersecurity Centre Director', position: 'Neutral technical lead.', interests: 'Accurate attribution.', objectives: 'Access to logs and servers within 48 hours.', redLines: 'Will not attribute without evidence.', preferred: 'A 30-day technical report.', personality: 'Technical, cautious, speaks plainly.', female: true),
        ],
      ),
      ConfScenario(
        'Escalating border tensions',
        'Troops are massing on both sides of the Arvenia–Belmora border after a patrol clash left two soldiers injured. Social media is spreading false rumours. Envoys meet urgently with a neighbouring state and a UN representative.',
        ['Agree immediate de-escalation steps', 'Set up a military hotline', 'Agree a joint message to the public'],
        [
          _chair('Host Country Coordinator', 'de-escalation, a hotline and public messaging'),
          ConfRole('a', 'Envoy of Arvenia', position: 'Its patrol was attacked inside its territory.', interests: 'Deterrence and national pride.', objectives: 'Belmora pulls back first.', redLines: 'No apology without an investigation.', preferred: 'Simultaneous pull-back verified by observers.', personality: 'Proud, firm, careful with words.'),
          ConfRole('b', 'Envoy of Belmora', position: 'Arvenian patrol crossed the line first.', interests: 'Security and domestic opinion.', objectives: 'Arvenia acknowledges the crossing.', redLines: 'No unilateral withdrawal.', preferred: 'Joint investigation and simultaneous pull-back.', personality: 'Tense, suspicious, but wants a way out.', female: true),
          ConfRole('c', 'Envoy of Castelan (neighbour)', position: 'Offers its territory for talks and observers.', interests: 'Avoiding a regional war.', objectives: 'A hotline within 24 hours.', redLines: 'Will not allow troops to cross its land.', preferred: 'A three-party military contact group.', personality: 'Warm, energetic mediator, practical ideas.'),
          ConfRole('d', 'UN Department of Political Affairs Representative', position: 'Neutral; offers good offices and fact-finding.', interests: 'Preventing conflict.', objectives: 'Consent for a small fact-finding team.', redLines: 'Needs both parties\' consent.', preferred: 'De-escalation plus fact-finding within a week.', personality: 'Calm, formal, quietly persuasive.', female: true),
        ],
      ),
      ConfScenario(
        'Emergency diplomatic consultation: evacuation',
        'Violent unrest has broken out in the capital of Dravia. Several embassies must evacuate their citizens through one airport and one land border. Their representatives hold an emergency consultation with Dravian officials.',
        ['Agree an evacuation timetable and order', 'Secure safe passage to the airport and border', 'Agree consular cooperation'],
        [
          _chair('Dean of the Diplomatic Corps', 'a coordinated evacuation', female: false),
          ConfRole('a', 'Ambassador of Arvenia', position: 'Has the largest number of citizens (2,000).', interests: 'Getting everyone out fast.', objectives: 'Priority flights and more airport slots.', redLines: 'No plan that leaves its citizens for last.', preferred: 'Slots in proportion to numbers.', personality: 'Urgent, demanding, protective of citizens.'),
          ConfRole('b', 'Ambassador of Belmora', position: 'Has aircraft available and offers seats to others.', interests: 'Leadership and goodwill.', objectives: 'Shared flights with cost-sharing.', redLines: 'Will not fly without security guarantees.', preferred: 'A pooled airlift coordinated by one cell.', personality: 'Generous, organised, likes clear rules.', female: true),
          ConfRole('c', 'Consul of Castelan (small mission)', position: 'Few staff; needs help reaching citizens outside the capital.', interests: 'Not being forgotten.', objectives: 'Seats on others\' flights; consular help.', redLines: 'None strong; very flexible.', preferred: 'Shared consular assistance.', personality: 'Polite, modest, grateful, asks practical questions.', female: true),
          ConfRole('d', 'Dravian Foreign Ministry Official', position: 'Wants an orderly evacuation without signalling collapse.', interests: 'Sovereignty and image.', objectives: 'Notified convoys; no foreign troops.', redLines: 'No foreign military on the ground.', preferred: 'Police-escorted convoys at set times.', personality: 'Stressed, defensive, cooperative when respected.'),
        ],
      ),
    ],
  ),
];
