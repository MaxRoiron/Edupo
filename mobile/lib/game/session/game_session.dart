import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/game.dart';

/// Type-agnostic run of a session: shuffles the games, chains them, adds up
/// the stars and knows when it is over.
class GameSession extends ChangeNotifier {
  /// [games] are played in a random order (all of them are kept).
  GameSession(Iterable<Game> games, {Random? random})
    : games = shuffle(games, random: random) {
    assert(this.games.isNotEmpty);
  }

  /// Random order, every game kept.
  static List<Game> shuffle(Iterable<Game> games, {Random? random}) =>
      (games.toList()..shuffle(random)).toList(growable: false);

  final List<Game> games;
  int _index = 0;
  int _score = 0;
  bool _finished = false;

  int get total => games.length;

  /// 1-based number of the current game.
  int get current => _index + 1;
  int get score => _score;

  /// Stars available in the whole session.
  int get maxScore => games.fold(0, (s, g) => s + g.payload.maxScore);
  bool get finished => _finished;
  Game get game => games[_index];

  /// The current game is over and earned [stars]; moves to the next one.
  void complete(int stars) {
    if (_finished) return;
    _score += stars;
    if (_index + 1 >= total) {
      _finished = true;
    } else {
      _index++;
    }
    notifyListeners();
  }
}
