import 'package:flutter/material.dart';
import '../../theme/political_identity.dart';
import '../../widgets/political_components.dart';
import '../data/game_repository.dart';
import '../game_theme.dart';
import '../models/party.dart';
import '../widgets/selection_list.dart';
import '../widgets/game_button.dart';
import '../../widgets/civic_components.dart';
import '../models/game_mode.dart';
import '../session/game_session_screen.dart';
import 'selection_screen.dart';

/// Mode "partis politiques": pick one or more parties.
class PartySelectScreen extends StatelessWidget {
  const PartySelectScreen({super.key, this.repository, this.onStart});
  final GameRepository? repository;
  final ValueChanged<List<String>>? onStart;

  SelectionEntry _entry(Party p) {
    final identity = politicalIdentity(p.id);
    final color = p.color ?? identity.color;
    return SelectionEntry(
      id: p.id,
      title: p.name,
      mark: _PartyMark(party: p),
      subtitleWidget: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Builder(
              builder: (context) => Text(
                p.orientation ?? identity.position,
                style: GameTheme.body(
                  13,
                  color: GameCardColors.of(context).muted,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _start(BuildContext context, List<String> ids) {
    Navigator.of(context).push(
      CivicPageRoute<void>(
        context: context,
        builder: (_) => GameSessionScreen(
          mode: GameMode.parties,
          ids: ids,
          repository: repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SelectionScreen(
    title: 'Choisis tes partis',
    subtitle: 'Un ou plusieurs partis pour ta partie.',
    loadEntries: () async => [
      for (final p
          in await (repository ?? GameRepository.instance).getParties())
        _entry(p),
    ],
    onStart: onStart ?? (ids) => _start(context, ids),
  );
}

/// Logo when the app has one, otherwise the party's acronym.
/// Raw party mark for the watermark: its logo, or its short name.
class _PartyMark extends StatelessWidget {
  const _PartyMark({required this.party});
  final Party party;

  @override
  Widget build(BuildContext context) {
    final logo = PartyMark.logos[party.id];
    return logo != null
        ? Image.asset('assets/images/$logo', cacheWidth: 150)
        : Text(party.shortName, style: GameTheme.title(15));
  }
}
