import '../mocks/parties_mock.dart';
import '../mocks/topics_mock.dart';
import '../models/game.dart';
import '../models/party.dart';
import '../models/topic.dart';
import 'local_game_repository.dart';

/// Single access point to game data. Widgets only talk to this class.
///
/// [fetchGames] is the only method to implement: [LocalGameRepository] reads
/// `assets/games/*.json`; an `ApiGameRepository` will replace it later
/// without changing anything else (see lib/game/README.md).
abstract class GameRepository {
  const GameRepository();

  static GameRepository instance = const LocalGameRepository();

  /// Games of [mode] (`structure_politique` | `partis_politiques`) having at
  /// least one tag in [tags]. Unknown types are already dropped.
  Future<List<Game>> fetchGames({
    required String mode,
    required List<String> tags,
  });

  /// Lists shown by the selection screens; their ids are the game tags.
  Future<List<Topic>> getTopics() async => topicsMock;
  Future<List<Party>> getParties() async => partiesMock;
}

/// Filter shared by the repositories: same mode and at least one common tag.
List<Game> filterGames(
  Iterable<Game> games, {
  required String mode,
  required List<String> tags,
}) => [
  for (final g in games)
    if (g.mode.id == mode && g.tags.any(tags.contains)) g,
];
