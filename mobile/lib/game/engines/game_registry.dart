import 'package:flutter/widgets.dart';
import '../models/game.dart';
import 'groups/groups_game.dart';
import 'quiz/quiz_game.dart';
import 'timeline/timeline_game.dart';

/// What every game receives from the session.
class GamePlayInfo {
  const GamePlayInfo({
    required this.current,
    required this.total,
    required this.score,
    required this.onCompleted,
    required this.onClose,
  });

  /// 1-based position of the game, number of games.
  final int current, total;

  /// Stars earned in the previous games of the session.
  final int score;

  /// Call once, when the player leaves the game, with the stars earned.
  final ValueChanged<int> onCompleted;
  final VoidCallback onClose;

  bool get isLast => current >= total;
}

typedef GameBuilder =
    Widget Function(BuildContext context, Game game, GamePlayInfo info);

/// Maps a game type to its widget. Adding a type = a payload class in
/// models/game.dart + a widget + one line here; the session is untouched.
class GameRegistry {
  const GameRegistry(this._builders);
  final Map<String, GameBuilder> _builders;

  bool supports(String type) => _builders.containsKey(type);

  /// Keeps only the games this registry can show.
  List<Game> playable(Iterable<Game> games) => [
    for (final g in games)
      if (supports(g.type)) g,
  ];

  Widget build(BuildContext context, Game game, GamePlayInfo info) =>
      _builders[game.type]!(context, game, info);

  static final defaults = GameRegistry({
    GameTypes.quiz: (context, game, info) => QuizGame(
      payload: game.payload as QuizPayload,
      reliability: game.reliability,
      info: info,
    ),
    GameTypes.timeline: (context, game, info) => TimelineGame(
      payload: game.payload as TimelinePayload,
      reliability: game.reliability,
      info: info,
    ),
    GameTypes.groups: (context, game, info) => GroupsGame(
      payload: game.payload as GroupsPayload,
      reliability: game.reliability,
      info: info,
    ),
  });
}
