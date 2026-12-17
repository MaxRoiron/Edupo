import 'package:flutter/material.dart';
import '../widgets/political_components.dart' show openPoliticalSource;

import '../models/structure_content.dart';
import '../theme/civic_theme.dart';
import '../widgets/territory_atlas.dart';

const _ink = Civic.ink;
const _violet = Civic.blue;
const _mint = Civic.citron;
const _coral = Civic.red;

enum _Section { map, election, law, territory, learn }

class StructureScreen extends StatefulWidget {
  const StructureScreen({super.key});

  @override
  State<StructureScreen> createState() => _StructureScreenState();
}

class _StructureScreenState extends State<StructureScreen> {
  final _tabsKey = GlobalKey();
  int _countryIndex = 0;
  int _selectedInstitution = 0;
  int _selectedStep = 0;
  int _territory = 0;
  int _quizIndex = 0;
  int _quizScore = 0;
  int? _quizAnswer;
  bool _quizComplete = false;
  _Section _section = _Section.map;

  StructureCountry get _country => structureCountries[_countryIndex];

  void _selectCountry(int index) {
    if (index == _countryIndex) return;
    setState(() {
      _countryIndex = index;
      _territory = 0;
      _selectedInstitution = 0;
      _selectedStep = 0;
      _quizIndex = 0;
      _quizScore = 0;
      _quizAnswer = null;
      _quizComplete = false;
    });
  }

  String get _mapFile => _country.code == 'fr'
      ? ['fr', 'fr-regions', 'fr-deps', 'fr-local'][_territory]
      : ['us', 'us-states', 'us-local', 'us-city'][_territory];

  void _openGeographicMap(StructureCountry country, String file) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Civic.paper,
        insetPadding: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${country.levels[_territory].title} · ${country.name}',
                      style: Civic.heading(20),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer la carte',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Flexible(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Image.asset(
                    'assets/images/maps/$file.png',
                    fit: BoxFit.contain,
                    semanticLabel:
                        'Carte de ${country.name} · ${country.levels[_territory].title}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final country = _country;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final titleSize = MediaQuery.sizeOf(context).width < 360
        ? (48 / textScale).clamp(23.0, 38.0)
        : 38.0;
    return Theme(
      data: Civic.theme(context),
      child: Scaffold(
        backgroundColor: Civic.paper,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SingleChildScrollView(
                key: const PageStorageKey('structure'),
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 38),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Eyebrow('L’ATLAS CITOYEN  /  01'),
                    const SizedBox(height: 12),
                    Text(
                      'Le pouvoir,\nça s’explique.',
                      style: Civic.heading(titleSize),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Explore les institutions, suis le chemin d’une loi et découvre où se prennent les décisions.',
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.5,
                        color: Civic.muted,
                      ),
                    ),
                    const SizedBox(height: 24),
                    const _Eyebrow('CHOISIS UN PAYS'),
                    const SizedBox(height: 11),
                    if (textScale > 1.5 &&
                        MediaQuery.sizeOf(context).width < 360)
                      Column(
                        children: [
                          for (var i = 0; i < structureCountries.length; i++)
                            Padding(
                              padding: EdgeInsets.only(bottom: i == 0 ? 9 : 0),
                              child: _CountryButton(
                                country: structureCountries[i],
                                selected: _countryIndex == i,
                                onTap: () => _selectCountry(i),
                              ),
                            ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          for (var i = 0; i < structureCountries.length; i++)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: i == 0 ? 9 : 0),
                                child: _CountryButton(
                                  country: structureCountries[i],
                                  selected: _countryIndex == i,
                                  onTap: () => _selectCountry(i),
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 22),
                    AnimatedSwitcher(
                      duration: Civic.duration(context, true),
                      switchInCurve: Curves.easeOutCubic,
                      child: _CountryHero(
                        key: ValueKey(country.code),
                        showAtlas: _section != _Section.territory,
                        country: country,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _SectionTabs(
                      key: _tabsKey,
                      selected: _section,
                      onSelect: (section) {
                        final movingAtlas =
                            (_section == _Section.territory) !=
                            (section == _Section.territory);
                        setState(() => _section = section);
                        if (movingAtlas) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) {
                              Scrollable.ensureVisible(
                                _tabsKey.currentContext!,
                                duration: Civic.duration(context, true),
                              );
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 22),
                    AnimatedSwitcher(
                      duration: Civic.duration(context, true),
                      switchInCurve: Curves.easeOutCubic,
                      child: KeyedSubtree(
                        key: ValueKey('${country.code}:${_section.name}'),
                        child: switch (_section) {
                          _Section.map => _institutions(country),
                          _Section.election => _elections(country),
                          _Section.law => _lawJourney(country),
                          _Section.territory => _territories(country),
                          _Section.learn => _learn(country),
                        },
                      ),
                    ),
                    const SizedBox(height: 30),
                    _Sources(country: country),
                    const SizedBox(height: 90),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _institutions(StructureCountry country) {
    final selected = country.institutions[_selectedInstitution];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          number: '01 · DIVISION DES POUVOIRS',
          title: 'La carte du pouvoir',
          subtitle: 'Appuie sur une institution pour voir son rôle concret.',
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE9E6ED)),
          ),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Civic.pale,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.groups_2_outlined, color: _violet),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Les institutions et leurs missions',
                        style: TextStyle(
                          color: _ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              const SizedBox(height: 8),
              for (var i = 0; i < country.institutions.length; i++) ...[
                _InstitutionTile(
                  institution: country.institutions[i],
                  selected: _selectedInstitution == i,
                  onTap: () => setState(() => _selectedInstitution = i),
                ),
                if (i < country.institutions.length - 1)
                  const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: Civic.duration(context, true),
          child: _InstitutionDetail(
            key: ValueKey(selected.name),
            institution: selected,
          ),
        ),
        const SizedBox(height: 20),
        _InsightCard(
          icon: Icons.lightbulb_outline_rounded,
          label: 'À RETENIR',
          text: country.keyIdea,
          color: _mint,
        ),
      ],
    );
  }

  Widget _elections(StructureCountry country) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _SectionHeading(
        number: '02',
        title: 'Comment on les choisit',
        subtitle: 'Chaque fonction suit ses propres règles de désignation.',
      ),
      const SizedBox(height: 16),
      _InsightCard(
        icon: Icons.how_to_vote_rounded,
        label: 'SYSTÈME ÉLECTORAL',
        text: country.electionIntro,
        color: _mint,
      ),
      const SizedBox(height: 16),
      for (var i = 0; i < country.elections.length; i++)
        _TerritoryLevel(
          index: i,
          level: country.elections[i],
          last: i == country.elections.length - 1,
        ),
    ],
  );

  Widget _lawJourney(StructureCountry country) {
    final step = country.lawSteps[_selectedStep];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          number: '03',
          title: 'Le voyage d’une loi',
          subtitle:
              'Une idée traverse plusieurs étapes avant de devenir une règle.',
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _ink,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            children: [
              for (var i = 0; i < country.lawSteps.length; i++) ...[
                _JourneyStep(
                  index: i,
                  step: country.lawSteps[i],
                  selected: i == _selectedStep,
                  last: i == country.lawSteps.length - 1,
                  onTap: () => setState(() => _selectedStep = i),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: Civic.duration(context, true),
          child: _InsightCard(
            key: ValueKey(_selectedStep),
            icon: Icons.arrow_outward_rounded,
            label: 'ÉTAPE ${_selectedStep + 1} · ${step.title.toUpperCase()}',
            text: step.detail,
            color: _coral,
          ),
        ),
      ],
    );
  }

  Widget _territories(StructureCountry country) {
    final level = country.levels[_territory];
    final isFrance = country.code == 'fr';
    final caption = _territory < 2
        ? null
        : (isFrance
              ? [
                  'Exemple régional : les quatre départements de Bretagne.',
                  'Exemple local : les limites des communes autour de Rennes.',
                ]
              : [
                  'Exemple local : les comtés du Colorado, autour de Denver.',
                  'À Denver, la ville et le comté partagent la même administration.',
                ])[_territory - 2];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(
          number: 'TERRITOIRES',
          title: 'Du pays à ta rue',
          subtitle: 'Choisis un niveau pour voir où se prennent les décisions.',
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 6,
          runSpacing: 5,
          children: [
            for (var i = 0; i < country.levels.length; i++)
              ChoiceChip(
                label: Text(country.levels[i].title),
                selected: i == _territory,
                onSelected: (_) => setState(() => _territory = i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (_territory < 2)
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: TerritoryAtlas(code: country.code),
          )
        else ...[
          Semantics(
            button: true,
            label: 'Agrandir la carte. $caption',
            child: InkWell(
              onTap: () => _openGeographicMap(country, _mapFile),
              borderRadius: BorderRadius.circular(18),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 1100 / 740,
                  child: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    child: Image.asset(
                      'assets/images/maps/$_mapFile.png',
                      key: ValueKey(_mapFile),
                      height: double.infinity,
                      width: double.infinity,
                      fit: BoxFit.fitWidth,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$caption Touchez pour agrandir.',
            style: const TextStyle(color: Civic.muted, height: 1.4),
          ),
        ],
        const SizedBox(height: 14),
        _TerritoryLevel(index: _territory, level: level, last: true),
        _InsightCard(
          icon: Icons.public_rounded,
          label: isFrance ? 'DÉCENTRALISATION' : 'FÉDÉRALISME',
          text: isFrance
              ? 'Les collectivités exercent des compétences fixées par la loi, notamment dans les transports et les services de proximité.'
              : 'Les États fédérés disposent de leurs propres institutions et déterminent les compétences de leurs collectivités locales.',
          color: _mint,
        ),
      ],
    );
  }

  Widget _learn(StructureCountry country) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _SectionHeading(
        number: '05',
        title: 'Les mots pour comprendre',
        subtitle:
            'Un petit lexique, puis cinq questions pour tester ce que tu as retenu.',
      ),
      const SizedBox(height: 17),
      ...country.terms.map((term) => _TermTile(term: term)),
      const SizedBox(height: 22),
      _quiz(country.quizzes),
    ],
  );

  void _answerQuiz(int index, StructureQuiz quiz) {
    if (_quizAnswer != null) return;
    setState(() {
      _quizAnswer = index;
      if (index == quiz.correct) _quizScore++;
    });
  }

  void _advanceQuiz(int total) {
    setState(() {
      if (_quizIndex + 1 == total) {
        _quizComplete = true;
      } else {
        _quizIndex++;
        _quizAnswer = null;
      }
    });
  }

  void _restartQuiz() => setState(() {
    _quizIndex = 0;
    _quizAnswer = null;
    _quizScore = 0;
    _quizComplete = false;
  });

  Widget _quiz(List<StructureQuiz> quizzes) {
    final quiz = quizzes[_quizIndex];
    final answered = _quizAnswer != null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Civic.pale,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Eyebrow(
            _quizComplete
                ? 'PARCOURS TERMINÉ'
                : 'QUESTION ${_quizIndex + 1} / ${quizzes.length}',
          ),
          const SizedBox(height: 9),
          LinearProgressIndicator(
            value: _quizComplete ? 1 : (_quizIndex + 1) / quizzes.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: Colors.white,
            color: _violet,
            semanticsLabel: 'Progression du quiz',
          ),
          if (_quizComplete) ...[
            const SizedBox(height: 18),
            Text('Ton résultat', style: Civic.heading(23)),
            const SizedBox(height: 7),
            Semantics(
              liveRegion: true,
              child: Text(
                '$_quizScore / ${quizzes.length} bonnes réponses',
                style: Civic.heading(30, color: _violet),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tu peux recommencer pour explorer les institutions à ton rythme.',
              style: TextStyle(color: _ink, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _restartQuiz,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Recommencer'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(quiz.question, style: Civic.heading(23)),
            const SizedBox(height: 15),
            for (var i = 0; i < quiz.answers.length; i++) ...[
              Semantics(
                button: true,
                selected: _quizAnswer == i,
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: answered ? null : () => _answerQuiz(i, quiz),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: answered && i == quiz.correct
                          ? const Color(0xFFDAF5E9)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: answered && i == quiz.correct
                            ? const Color(0xFF59BA90)
                            : _quizAnswer == i
                            ? _violet
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          answered && i == quiz.correct
                              ? Icons.check_circle_rounded
                              : _quizAnswer == i
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 19,
                          color: answered && i == quiz.correct
                              ? Civic.green
                              : _violet,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            quiz.answers[i],
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (i < quiz.answers.length - 1) const SizedBox(height: 8),
            ],
            if (answered) ...[
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Text(
                  _quizAnswer == quiz.correct
                      ? 'Bravo, c’est juste !'
                      : 'Pas tout à fait. La bonne réponse est en vert.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                quiz.explanation,
                style: const TextStyle(color: _ink, height: 1.4),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () => openPoliticalSource(context, quiz.sourceUrl),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Source : ${quiz.sourceLabel}',
                          style: const TextStyle(
                            color: _violet,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 16,
                        color: _violet,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _advanceQuiz(quizzes.length),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    _quizIndex + 1 == quizzes.length
                        ? 'Voir mon résultat'
                        : 'Question suivante',
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.8,
      color: _violet,
    ),
  );
}

class _CountryButton extends StatelessWidget {
  const _CountryButton({
    required this.country,
    required this.selected,
    required this.onTap,
  });
  final StructureCountry country;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? _ink : Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
          child: Row(
            children: [
              Text(country.flag, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  country.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : _ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CountryHero extends StatelessWidget {
  const _CountryHero({
    super.key,
    required this.country,
    required this.showAtlas,
  });
  final bool showAtlas;
  final StructureCountry country;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xff162747),
      borderRadius: BorderRadius.circular(24),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showAtlas)
            TerritoryAtlas(code: country.code)
          else
            const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  country.system,
                  style: const TextStyle(
                    color: _mint,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  country.headline,
                  style: Civic.heading(27, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final _Section selected;
  final ValueChanged<_Section> onSelect;
  static const _labels = <_Section, String>{
    _Section.map: 'Institutions',
    _Section.election: 'Élections',
    _Section.law: 'Une loi',
    _Section.territory: 'Territoires',
    _Section.learn: 'Lexique + quiz',
  };
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 7,
    runSpacing: 8,
    children: [
      for (final section in _Section.values)
        Semantics(
          button: true,
          selected: selected == section,
          child: Material(
            color: selected == section ? _violet : Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelect(section),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Text(
                  _labels[section]!,
                  style: TextStyle(
                    color: selected == section ? Colors.white : _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.number,
    required this.title,
    required this.subtitle,
  });
  final String number;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Eyebrow('EXPLORER  /  $number'),
      const SizedBox(height: 7),
      Text(title, style: Civic.heading(27)),
      const SizedBox(height: 6),
      Text(
        subtitle,
        style: const TextStyle(color: Civic.muted, fontSize: 13, height: 1.45),
      ),
    ],
  );
}

class _InstitutionTile extends StatelessWidget {
  const _InstitutionTile({
    required this.institution,
    required this.selected,
    required this.onTap,
  });
  final StructureInstitution institution;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? const Color(0xFFF1EDFF) : const Color(0xFFF8F8F9),
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 33,
                height: 33,
                decoration: BoxDecoration(
                  color: selected ? _violet : Colors.white,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  _powerIcon(institution.power),
                  size: 19,
                  color: selected ? Colors.white : _violet,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      institution.name,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      institution.role,
                      style: const TextStyle(color: Civic.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.arrow_forward_rounded : Icons.add_rounded,
                size: 18,
                color: _violet,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

IconData _powerIcon(String power) => switch (power) {
  'Exécutif' => Icons.bolt_rounded,
  'Législatif' => Icons.edit_note_rounded,
  'Judiciaire' => Icons.balance_rounded,
  'Contrôle' => Icons.verified_user_outlined,
  _ => Icons.hub_outlined,
};

class _InstitutionDetail extends StatelessWidget {
  const _InstitutionDetail({super.key, required this.institution});
  final StructureInstitution institution;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xFFE9E4FA),
      borderRadius: BorderRadius.circular(25),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          institution.power.toUpperCase(),
          style: const TextStyle(
            color: _violet,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 7),
        Text(institution.name, style: Civic.heading(21)),
        const SizedBox(height: 9),
        Text(
          institution.detail,
          style: const TextStyle(color: _ink, fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .70),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome_outlined, size: 17, color: _violet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dans la pratique : ${institution.example}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: _ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    super.key,
    required this.icon,
    required this.label,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: _ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          text,
          style: const TextStyle(
            color: _ink,
            fontSize: 13,
            height: 1.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({
    required this.index,
    required this.step,
    required this.selected,
    required this.last,
    required this.onTap,
  });
  final int index;
  final StructureStep step;
  final bool selected;
  final bool last;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 39,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: selected
                        ? _mint
                        : Colors.white.withValues(alpha: .17),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: selected ? _ink : Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!last)
                    Container(
                      width: 1.5,
                      height: 45,
                      color: Colors.white.withValues(alpha: .3),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: TextStyle(
                        color: selected ? _mint : Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      step.summary,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .75),
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TerritoryLevel extends StatelessWidget {
  const _TerritoryLevel({
    required this.index,
    required this.level,
    required this.last,
  });
  final int index;
  final StructureLevel level;
  final bool last;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 51 - index * 4,
          height: 51 - index * 4,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: [
              _violet,
              const Color(0xFF9C7AF0),
              const Color(0xFFBE9CF1),
              _coral,
            ][index],
            shape: BoxShape.circle,
          ),
          child: Icon(
            [
              Icons.public,
              Icons.map_outlined,
              Icons.grid_view_rounded,
              Icons.place_outlined,
            ][index],
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level.title,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                Text(
                  level.subtitle,
                  style: const TextStyle(color: Civic.muted, fontSize: 11),
                ),
                const SizedBox(height: 7),
                Text(
                  'Exemple · ${level.example}',
                  style: const TextStyle(
                    color: _violet,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _TermTile extends StatelessWidget {
  const _TermTile({required this.term});
  final StructureTerm term;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          term.word,
          style: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          term.definition,
          style: const TextStyle(color: Civic.muted, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );
}

class _Sources extends StatelessWidget {
  const _Sources({required this.country});
  final StructureCountry country;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFFDFDAE8)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Eyebrow('POUR ALLER PLUS LOIN'),
        const SizedBox(height: 5),
        const Text(
          'Sources officielles · vérifiées le 10 novembre 2026',
          style: TextStyle(color: Civic.muted, fontSize: 11),
        ),
        const SizedBox(height: 9),
        for (final source in country.sources)
          InkWell(
            onTap: () => openPoliticalSource(context, source.url),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      source.label,
                      style: const TextStyle(
                        color: _violet,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.open_in_new_rounded,
                    color: _violet,
                    size: 15,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
