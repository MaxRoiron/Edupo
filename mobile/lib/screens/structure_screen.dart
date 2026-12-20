import 'package:flutter/material.dart';
import '../widgets/political_components.dart' show openPoliticalSource;

import '../models/structure_content.dart';
import '../repositories/structure_repository.dart';
import '../theme/civic_theme.dart';
import '../widgets/territory_atlas.dart';

part 'structure/navigation.dart';
part 'structure/institutions.dart';
part 'structure/learning.dart';
part 'structure/quiz.dart';

const _ink = Civic.ink;
const _violet = Civic.blue;
const _mint = Civic.citron;
const _coral = Civic.red;

enum _Section { map, election, law, territory, learn }

class StructureScreen extends StatefulWidget {
  const StructureScreen({
    super.key,
    this.repository = const StructureRepository(),
  });
  final StructureRepository repository;

  @override
  State<StructureScreen> createState() => _StructureScreenState();
}

class _StructureScreenState extends State<StructureScreen>
    with WidgetsBindingObserver {
  StructureCatalog _catalog = StructureCatalog.bundled;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await for (final edition in widget.repository.editions(
        _catalog.revision,
      )) {
        if (!mounted) return;
        setState(() {
          _catalog = edition;
          _resetSelection();
        });
      }
    } finally {
      _refreshing = false;
    }
  }

  final _tabsKey = GlobalKey();
  int _countryIndex = 0;
  int _selectedInstitution = 0;
  int _selectedStep = 0;
  int _territory = 0;
  _QuizProgress _progress = _QuizProgress();
  _Section _section = _Section.map;

  StructureCountry get _country => _catalog.countries[_countryIndex];

  void _selectCountry(int index) {
    if (index == _countryIndex) return;
    setState(() {
      _countryIndex = index;
      _resetSelection();
    });
  }

  void _resetSelection() {
    _territory = 0;
    _selectedInstitution = 0;
    _selectedStep = 0;
    _progress = _QuizProgress();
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
                    Row(
                      children: [
                        const Expanded(child: _Eyebrow('CHOISIS UN PAYS')),
                        IconButton(
                          tooltip: 'Actualiser les institutions',
                          icon: const Icon(Icons.refresh_rounded),
                          onPressed: _refresh,
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    if (textScale > 1.5 &&
                        MediaQuery.sizeOf(context).width < 360)
                      Column(
                        children: [
                          for (var i = 0; i < _catalog.countries.length; i++)
                            Padding(
                              padding: EdgeInsets.only(bottom: i == 0 ? 9 : 0),
                              child: _CountryButton(
                                country: _catalog.countries[i],
                                selected: _countryIndex == i,
                                onTap: () => _selectCountry(i),
                              ),
                            ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          for (var i = 0; i < _catalog.countries.length; i++)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(right: i == 0 ? 9 : 0),
                                child: _CountryButton(
                                  country: _catalog.countries[i],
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
                    _Sources(country: country, checkedAt: _catalog.checkedAt),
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
            child: TerritoryAtlas(
              code: country.code,
              profiles: country.territories,
            ),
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
      _QuizPanel(country.quizzes, _progress),
    ],
  );
}
