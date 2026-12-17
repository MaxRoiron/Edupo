import 'package:flutter/material.dart';
import '../data/game_repository.dart';
import '../models/topic.dart';
import '../widgets/selection_list.dart';
import '../../widgets/civic_components.dart';
import '../models/game_mode.dart';
import '../session/game_session_screen.dart';
import 'selection_screen.dart';

/// Mode "structure politique": pick one or more themes.
class TopicSelectScreen extends StatelessWidget {
  const TopicSelectScreen({super.key, this.repository, this.onStart});
  final GameRepository? repository;
  final ValueChanged<List<String>>? onStart;

  static IconData iconFor(String topicId) => switch (topicId) {
    'republique' => Icons.flag_rounded,
    'constitution' => Icons.menu_book_rounded,
    'assemblee' => Icons.account_balance_rounded,
    'senat' => Icons.apartment_rounded,
    'parcours-loi' => Icons.route_rounded,
    'executif' => Icons.badge_rounded,
    'conseil-constitutionnel' => Icons.gavel_rounded,
    'elections' => Icons.how_to_vote_rounded,
    _ => Icons.article_rounded,
  };

  SelectionEntry _entry(Topic t) => SelectionEntry(
    id: t.id,
    title: t.label,
    subtitle: t.description,
    mark: Icon(iconFor(t.id)),
  );

  void _start(BuildContext context, List<String> ids) {
    Navigator.of(context).push(
      CivicPageRoute<void>(
        context: context,
        builder: (_) => GameSessionScreen(
          mode: GameMode.structure,
          ids: ids,
          repository: repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SelectionScreen(
    title: 'Choisis tes thèmes',
    subtitle: 'Un ou plusieurs thèmes pour ta partie.',
    loadEntries: () async => [
      for (final t in await (repository ?? GameRepository.instance).getTopics())
        _entry(t),
    ],
    onStart: onStart ?? (ids) => _start(context, ids),
  );
}
