import 'package:flutter/material.dart';
import '../models/political_party.dart';
import '../widgets/representative_photo.dart';
import 'compare_programs_screen.dart';
import '../repositories/political_repository.dart';
import '../theme/civic_theme.dart';
import '../theme/political_identity.dart';
import '../widgets/civic_components.dart';
import '../widgets/political_components.dart';
import 'program_detail_screen.dart';
import 'text_reader_screen.dart';

class ProgramsScreen extends StatefulWidget {
  const ProgramsScreen({super.key, this.repository});
  final PoliticalRepository? repository;
  @override
  State<ProgramsScreen> createState() => _ProgramsScreenState();
}

class _ProgramsScreenState extends State<ProgramsScreen>
    with WidgetsBindingObserver {
  late Future<PoliticalCatalog> _catalog;
  final _search = TextEditingController();
  final _introKey = GlobalKey();
  final _scroll = ScrollController();
  bool _measures = false;
  CampaignSection _section = CampaignSection.running;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  void _load() {
    final repository = widget.repository ?? PoliticalRepository.instance;
    _catalog = repository.load();
    if (widget.repository == null) _refresh();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    try {
      final next = await (widget.repository ?? PoliticalRepository.instance)
          .refresh();
      if (mounted) setState(() => _catalog = Future.value(next));
    } catch (_) {
      if (mounted) {
        setState(
          () => _catalog = (widget.repository ?? PoliticalRepository.instance)
              .load(),
        );
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _showResults({bool animate = false}) {
    final intro = _introKey.currentContext?.findRenderObject();
    if (!_scroll.hasClients || intro is! RenderBox) return;
    final offset = intro.size.height.clamp(
      _scroll.position.minScrollExtent,
      _scroll.position.maxScrollExtent,
    );
    if (animate && Civic.duration(context, true) != Duration.zero) {
      _scroll.animateTo(
        offset,
        duration: Civic.duration(context, true),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(offset);
    }
  }

  void _changeFilters(VoidCallback change) {
    setState(change);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showResults();
    });
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: Civic.theme(context),
    child: Scaffold(
      backgroundColor: Civic.paper,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: FutureBuilder<PoliticalCatalog>(
              future: _catalog,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _state(
                    'Le dossier n’a pas pu être chargé.',
                    'Réessayer',
                    () => setState(_load),
                    Icons.cloud_off_outlined,
                  );
                }
                if (!snapshot.hasData) {
                  return Center(
                    child: Semantics(
                      liveRegion: true,
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            semanticsLabel: 'Chargement du dossier politique',
                          ),
                          SizedBox(height: 18),
                          Text(
                            'Chargement du dossier…',
                            style: TextStyle(color: Civic.muted),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return _content(snapshot.requireData);
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _state(
    String message,
    String action,
    VoidCallback onTap,
    IconData icon,
  ) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: Civic.blue),
          const SizedBox(height: 18),
          Text(message, textAlign: TextAlign.center, style: Civic.heading(23)),
          const SizedBox(height: 20),
          CivicButton(label: action, onPressed: onTap),
        ],
      ),
    ),
  );

  Widget _candidatePanel(
    IndependentCandidacy candidate,
    List<PoliticalProposal> proposals,
  ) => PoliticalPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PoliticalLabel('HORS DES FICHES PARTIS'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Text(candidate.name, style: Civic.heading(22))),
            const SizedBox(width: 10),
            RepresentativePhoto(candidate.name, media: candidate.portrait),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          candidate.affiliation,
          style: const TextStyle(color: Civic.muted, height: 1.5),
        ),
        const SizedBox(height: 12),
        Text(
          candidate.summary,
          style: const TextStyle(color: Civic.ink, height: 1.6),
        ),
        for (final proposal in proposals)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  proposal.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Civic.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${proposal.summary}\n${proposal.context}',
                  style: const TextStyle(color: Civic.muted, height: 1.6),
                ),
              ],
            ),
          ),
        for (final unknown in candidate.unknowns)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              unknown,
              style: const TextStyle(color: Civic.muted, height: 1.6),
            ),
          ),
        SourcesButton(sources: candidate.sources),
      ],
    ),
  );

  Widget _content(PoliticalCatalog catalog) {
    final query = normalizePoliticalSearch(_search.text.trim());
    final selection = catalog.forSection(_section);
    final parties = selection.parties.where((p) => p.matches(query)).toList();
    final measures = <({PoliticalParty party, PoliticalProposal proposal})>[
      for (final party in selection.parties)
        for (final proposal in party.proposals)
          if (normalizePoliticalSearch(
            '${party.name} ${party.abbreviation} ${party.leadership.map((p) => p.name).join(' ')} ${party.election2027.people.map((p) => p.name).join(' ')} ${proposal.theme} ${proposal.title} ${proposal.summary} ${proposal.detail} ${proposal.context}',
          ).contains(query))
            (party: party, proposal: proposal),
    ];
    final others =
        <
          ({IndependentCandidacy candidate, List<PoliticalProposal> proposals})
        >[];
    for (final candidate in selection.additionalCandidates) {
      final byName = normalizePoliticalSearch(
        '${candidate.name} ${candidate.affiliation}',
      ).contains(query);
      final matched = candidate.proposals
          .where(
            (m) =>
                byName ||
                normalizePoliticalSearch(
                  '${m.theme} ${m.title} ${m.summary} ${m.detail} ${m.context}',
                ).contains(query),
          )
          .toList();
      if (matched.isNotEmpty ||
          (!_measures &&
              (byName ||
                  normalizePoliticalSearch(
                    candidate.summary,
                  ).contains(query)))) {
        others.add((candidate: candidate, proposals: matched));
      }
    }
    final count = _measures ? measures.length : parties.length;
    final total =
        count +
        (_measures
            ? others.fold<int>(0, (n, entry) => n + entry.proposals.length)
            : others.length);
    final unit = _measures ? 'mesure' : 'fiche';
    return CustomScrollView(
      key: const PageStorageKey('political-feed'),
      controller: _scroll,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            key: _introKey,
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CivicWordmark(),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Actualiser les partis',
                      onPressed: _refresh,
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Civic.blue,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Comprendre ce dossier',
                      onPressed: () => _method(catalog),
                      icon: const Icon(
                        Icons.info_outline_rounded,
                        color: Civic.blue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const PoliticalLabel('LE CAP SUR 2027'),
                const SizedBox(height: 14),
                Text('La politique,\nen clair.', style: Civic.heading(36)),
                const SizedBox(height: 14),
                const Text(
                  'Les partis, les candidatures et les idées.\nDes repères pour vous faire votre avis.',
                  style: TextStyle(
                    color: Civic.muted,
                    fontSize: 15,
                    height: 1.55,
                  ),
                ),
                if (selection.parties.length >= 2 &&
                    selection.parties.any((p) => p.proposals.isNotEmpty)) ...[
                  const SizedBox(height: 20),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Civic.blue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(64),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                    onPressed: () => Navigator.push(
                      context,
                      CivicPageRoute(
                        context: context,
                        builder: (_) =>
                            CompareProgramsScreen(catalog: selection),
                      ),
                    ),
                    child: Row(
                      children: [
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            color: Color(0x2EFFFFFF),
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(7),
                            child: Icon(Icons.compare_arrows_rounded, size: 26),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Comparer deux partis',
                            style: Civic.heading(17, color: Colors.white),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.arrow_forward_rounded, size: 22),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 5),
                      child: Icon(
                        Icons.verified_outlined,
                        size: 15,
                        color: Civic.blue,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Édition du ${politicalDate(catalog.checkedAt)}',
                        style: const TextStyle(
                          color: Civic.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        PinnedHeaderSliver(
          child: ColoredBox(
            color: Civic.paper,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _search,
                    onTap: () => _showResults(animate: true),
                    onSubmitted: (_) => FocusScope.of(context).unfocus(),
                    onChanged: (_) => _changeFilters(() {}),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Parti, personne ou mesure',
                      labelText: 'Parti, personne ou mesure',
                      floatingLabelBehavior: FloatingLabelBehavior.never,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Effacer la recherche',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => _changeFilters(_search.clear),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _sectionTabs(),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _mode(
                        'Partis',
                        !_measures,
                        () => _changeFilters(() => _measures = false),
                      ),
                      _mode(
                        'Mesures',
                        _measures,
                        () => _changeFilters(() => _measures = true),
                      ),
                      Text(
                        '$total $unit${total > 1 ? 's' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Civic.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_section != CampaignSection.running &&
            (count > 0 || others.isNotEmpty))
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 10),
              child: Text(
                _section == CampaignSection.withdrawals
                    ? _measures
                          ? 'Mesures documentées avant le retrait ou portées par le parti.'
                          : 'Candidatures retirées · Les partis peuvent poursuivre leur activité ou soutenir une autre candidature.'
                    : 'Soutiens, candidatures conditionnelles et partis sans candidature confirmée.',
                style: const TextStyle(
                  color: Civic.muted,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ),
          ),
        if (count == 0 && others.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
              child: PoliticalPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      catalog.parties.isEmpty &&
                              catalog.additionalCandidates.isEmpty
                          ? 'Le dossier est encore vide.'
                          : 'Aucun résultat pour ces critères.',
                      style: Civic.heading(22),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Essayez un autre nom ou un autre thème.',
                      style: TextStyle(color: Civic.muted),
                    ),
                    TextButton(
                      onPressed: () => _changeFilters(() {
                        _search.clear();
                        _measures = false;
                      }),
                      child: const Text('Réinitialiser les filtres'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverList.builder(
            itemCount: count,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _measures
                  ? ProposalCard(
                      proposal: measures[index].proposal,
                      party: measures[index].party,
                      onTap: () => Navigator.push(
                        context,
                        CivicPageRoute(
                          context: context,
                          builder: (_) => TextReaderScreen(
                            party: measures[index].party,
                            proposal: measures[index].proposal,
                          ),
                        ),
                      ),
                    )
                  : _partyCard(parties[index]),
            ),
          ),
        ),
        for (final entry in others)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: _candidatePanel(entry.candidate, entry.proposals),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  catalog.electionNotice,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Civic.muted,
                    height: 1.6,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _method(catalog),
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: const Text('Périmètre et méthode'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTabs() {
    final large = MediaQuery.textScalerOf(context).scale(13) > 17;
    final tabs = [
      for (final section in CampaignSection.values)
        Semantics(
          button: true,
          selected: _section == section,
          label: section == CampaignSection.withdrawals
              ? 'Candidatures retirées'
              : section.label,
          child: Material(
            color: _section == section ? Civic.blue : Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                if (_section == section) return;
                FocusScope.of(context).unfocus();
                _changeFilters(() {
                  _section = section;
                  _search.clear();
                  _measures = false;
                });
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Center(
                    child: ExcludeSemantics(
                      child: Text(
                        section.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _section == section ? Colors.white : Civic.ink,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];
    if (large) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(spacing: 6, children: tabs),
      );
    }
    return Row(
      spacing: 6,
      children: [for (final tab in tabs) Expanded(child: tab)],
    );
  }

  Widget _mode(String label, bool selected, VoidCallback onTap) =>
      PoliticalChoiceChip(label: label, selected: selected, onSelected: onTap);

  Widget _partyOverview(PoliticalParty party, PoliticalIdentity identity) {
    final election = party.election2027;
    final representative = party.representative;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;
    final compactPhoto = MediaQuery.sizeOf(context).width < 360 || largeText;
    final details = [
      const SizedBox(height: 9),
      Wrap(
        spacing: 7,
        runSpacing: 5,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PoliticalPositionFlag(party.identity),
          Text(
            election.withdrawal?.outcome ?? election.label,
            style: TextStyle(
              color: identity.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      if (representative != null) ...[
        const SizedBox(height: 7),
        Text(
          representative,
          style: const TextStyle(
            color: Civic.ink,
            fontSize: 13,
            fontWeight: FontWeight.w700,
            height: 1.35,
          ),
        ),
      ],
      const SizedBox(height: 3),
      Text(
        '${party.proposals.length} proposition${party.proposals.length > 1 ? 's' : ''}',
        style: TextStyle(
          color: identity.ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];
    final title = Text(
      party.name,
      maxLines: largeText ? null : 2,
      overflow: largeText ? null : TextOverflow.ellipsis,
      style: Civic.heading(17),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PartyMark(party, size: 43),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              party.abbreviation,
                              style: TextStyle(
                                color: identity.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (!largeText) ...[
                              const SizedBox(height: 2),
                              title,
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (largeText) ...[
                    const SizedBox(height: 6),
                    title,
                  ] else
                    ...details,
                ],
              ),
            ),
            if (representative != null) ...[
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: compactPhoto ? 72 : 91,
                  maxHeight: compactPhoto ? 80 : 101,
                ),
                child: RepresentativePhoto(
                  representative,
                  media: party.representativePortrait,
                  color: identity.color,
                ),
              ),
            ],
          ],
        ),
        if (largeText) ...details,
      ],
    );
  }

  Widget _partyCard(PoliticalParty party) {
    final identity = party.identity;
    final election = party.election2027;
    final withdrawal = election.withdrawal;
    return Material(
      key: ValueKey('party-card-${party.id}'),
      color: identity.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: identity.border, width: 1.25),
      ),
      clipBehavior: Clip.antiAlias,
      child: CivicPress(
        radius: 20,
        onTap: () => Navigator.push(
          context,
          CivicPageRoute(
            context: context,
            builder: (_) => ProgramDetailScreen(party: party),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 6, color: identity.color),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _partyOverview(party, identity),
                  if (withdrawal != null ||
                      _section != CampaignSection.running) ...[
                    const SizedBox(height: 10),
                    if (withdrawal != null)
                      Text(
                        'Retrait du ${politicalDate(withdrawal.date)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Civic.muted,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      election.summary,
                      style: const TextStyle(
                        color: Civic.ink,
                        height: 1.5,
                        fontSize: 13,
                      ),
                    ),
                    if (withdrawal != null)
                      SourcesButton(
                        sources: party.sourcesFor(election.sourceIds),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _method(PoliticalCatalog catalog) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Civic.paper,
    builder: (context) => FractionallySizedBox(
      heightFactor: .85,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Des repères,\npas des consignes.',
                    style: Civic.heading(28),
                  ),
                ),
                IconButton(
                  tooltip: 'Fermer la méthode',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              catalog.scope,
              style: const TextStyle(color: Civic.ink, height: 1.7),
            ),
            const SizedBox(height: 20),
            Text(
              catalog.electionNotice,
              style: const TextStyle(color: Civic.muted, height: 1.6),
            ),
            const SizedBox(height: 20),
            const Text(
              'Les synthèses sont éditoriales et sourcées. Elles distinguent la direction du parti, la candidature annoncée et la validation officielle. Les programmes antérieurs à 2027 portent leur contexte. Les propositions ne constituent pas une liste exhaustive ni un classement.',
              style: TextStyle(color: Civic.muted, height: 1.6),
            ),
            const SizedBox(height: 12),
            const Text(
              'Les repères gauche, centre et droite sont des indications éditoriales simplifiées. Ils ne résument pas les courants, les alliances ou toutes les positions d’un parti. Les couleurs servent à identifier les fiches, sans ordre de préférence.',
              style: TextStyle(color: Civic.muted, height: 1.6),
            ),
            const SizedBox(height: 20),
            Text(
              'Version documentaire du ${politicalDate(catalog.checkedAt)}. Lecture hors ligne ; les annonces postérieures nécessitent une nouvelle édition du dossier.',
              style: const TextStyle(color: Civic.muted, height: 1.6),
            ),
            for (final candidate in catalog.additionalCandidates) ...[
              const SizedBox(height: 22),
              _candidatePanel(candidate, candidate.proposals),
            ],
            SourcesButton(
              sources: catalog.sources,
              label: 'Règles de la présidentielle',
            ),
          ],
        ),
      ),
    ),
  );
}
