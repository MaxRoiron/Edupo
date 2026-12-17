import 'package:flutter/material.dart';

import '../models/political_party.dart';
import '../theme/civic_theme.dart';
import '../theme/political_identity.dart';
import '../widgets/civic_components.dart';
import '../widgets/political_components.dart';
import 'text_reader_screen.dart';

class CompareProgramsScreen extends StatefulWidget {
  const CompareProgramsScreen({super.key, required this.catalog});
  final PoliticalCatalog catalog;

  @override
  State<CompareProgramsScreen> createState() => _CompareProgramsScreenState();
}

class _CompareProgramsScreenState extends State<CompareProgramsScreen> {
  late final List<String> _themes;
  late final List<PoliticalParty> _pair;
  late String _theme;

  @override
  void initState() {
    super.initState();
    final parties = widget.catalog.parties;
    _themes =
        parties.expand((p) => p.proposals.map((m) => m.theme)).toSet().toList()
          ..sort(
            (a, b) => normalizePoliticalSearch(
              a,
            ).compareTo(normalizePoliticalSearch(b)),
          );
    // Start on a theme covered by two parties, in catalogue order.
    _theme = _themes.firstWhere(
      (t) => parties.where((p) => _covers(p, t)).length >= 2,
      orElse: () => _themes.first,
    );
    _pair = [
      ...parties.where((p) => _covers(p, _theme)),
      ...parties.where((p) => !_covers(p, _theme)),
    ].take(2).toList();
  }

  bool _covers(PoliticalParty party, String theme) =>
      party.proposals.any((m) => m.theme == theme);

  String _coverageLabel(String theme) {
    final covered = _pair.where((party) => _covers(party, theme)).toList();
    return switch (covered.length) {
      2 => 'Mesures des deux partis',
      1 => 'Mesures de ${covered.single.abbreviation} uniquement',
      _ => 'Aucune mesure pour ces deux partis',
    };
  }

  Future<void> _pick(int? slot) async {
    final parties = widget.catalog.parties;
    final result = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Civic.paper,
      showDragHandle: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .82,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      slot == null ? 'Choisir un thème' : 'Choisir un parti',
                      style: Civic.heading(24),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fermer',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (slot == null)
                for (final (index, theme) in _themes.indexed)
                  ListTile(
                    selected: _theme == theme,
                    leading: Icon(politicalThemeIcon(theme)),
                    title: Text(theme),
                    subtitle: Text(_coverageLabel(theme)),
                    trailing: _theme == theme
                        ? const Icon(Icons.check_rounded)
                        : null,
                    onTap: () => Navigator.pop(context, index),
                  )
              else
                for (final (index, party) in parties.indexed)
                  if (party != _pair[1 - slot])
                    ListTile(
                      selected: _pair[slot] == party,
                      leading: PartyMark(party, size: 38),
                      title: Text(party.name),
                      subtitle: !_covers(party, _theme)
                          ? const Text('Thème non documenté')
                          : null,
                      trailing: _pair[slot] == party
                          ? const Icon(Icons.check_rounded)
                          : null,
                      onTap: () => Navigator.pop(context, index),
                    ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    setState(() {
      if (slot == null) {
        _theme = _themes[result];
      } else {
        _pair[slot] = parties[result];
      }
    });
  }

  @override
  Widget build(BuildContext context) => PoliticalPage(
    title: 'Comparer',
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Un thème, deux partis.', style: Civic.heading(29)),
          const SizedBox(height: 10),
          const Text(
            'Choisissez un thème et deux formations. Touchez une mesure pour lire son contexte et ses sources.',
            style: TextStyle(color: Civic.muted, height: 1.5),
          ),
          const SizedBox(height: 20),
          CivicButton(
            label: _theme,
            icon: Icons.expand_more_rounded,
            onPressed: () => _pick(null),
          ),
          const SizedBox(height: 10),
          for (final slot in [0, 1])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _partyPicker(slot),
            ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: Civic.duration(context),
            child: Column(
              key: ValueKey((_theme, _pair[0].id, _pair[1].id)),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    '$_theme · ${_pair[0].abbreviation} et ${_pair[1].abbreviation}',
                    style: Civic.heading(19),
                  ),
                ),
                const SizedBox(height: 12),
                for (final party in _pair) ...[
                  _measures(party),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
          Text(
            'Dossier du ${politicalDate(widget.catalog.checkedAt)}. Les mesures peuvent provenir de publications différentes et ne constituent pas des programmes définitifs.',
            style: const TextStyle(
              color: Civic.muted,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _partyPicker(int slot) {
    final party = _pair[slot];
    final identity = politicalIdentity(party.id);
    return Material(
      color: identity.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: identity.border),
      ),
      child: Semantics(
        button: true,
        label: 'Changer le parti ${slot + 1}',
        child: CivicPress(
          onTap: () => _pick(slot),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                PartyMark(party, size: 40),
                const SizedBox(width: 10),
                Expanded(child: Text(party.name, style: Civic.heading(16))),
                const Icon(Icons.unfold_more_rounded, color: Civic.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _measures(PoliticalParty party) {
    final measures = party.proposals.where((m) => m.theme == _theme);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (measures.isEmpty)
          PoliticalPanel(
            child: Text(
              '${party.name} · Aucune mesure documentée sur ce thème dans Édupo. Cela ne permet pas de déduire la position du parti.',
              style: const TextStyle(color: Civic.muted, height: 1.5),
            ),
          ),
        for (final proposal in measures)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ProposalCard(
              party: party,
              proposal: proposal,
              onTap: () => Navigator.push(
                context,
                CivicPageRoute(
                  context: context,
                  builder: (_) =>
                      TextReaderScreen(party: party, proposal: proposal),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
