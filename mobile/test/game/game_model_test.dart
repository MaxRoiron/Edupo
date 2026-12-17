import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/data/game_repository.dart';
import 'package:mobile/game/engines/timeline/timeline_game.dart';
import 'package:mobile/game/models/game.dart';
import 'package:mobile/game/models/game_mode.dart';
import 'package:mobile/game/session/game_session.dart';

Map<String, dynamic> quizJson(
  String id, {
  String mode = 'structure_politique',
  List<String> tags = const ['senat'],
}) => {
  'id': id,
  'mode': mode,
  'tags': tags,
  'type': 'quiz',
  'verifiable': true,
  'data': {
    'prompt': 'Q $id ?',
    'choices': {'A': 'oui', 'B': 'non'},
    'correct': 'A',
    'explanation': 'E',
  },
};

Map<String, dynamic> timelineJson(
  String id, {
  List<String> tags = const ['constitution'],
  bool dates = true,
  int n = 3,
}) => {
  'id': id,
  'mode': 'structure_politique',
  'tags': tags,
  'type': 'timeline',
  'verifiable': false,
  'data': {
    'title': 'T',
    'instruction': 'Ordonne.',
    'items': [
      for (var i = 1; i <= n; i++)
        {
          'id': '$i',
          'label': 'Événement $i',
          if (dates) 'dateLabel': '${1900 + i}',
        },
    ],
  },
};

void main() {
  group('parsing', () {
    test('quiz keeps the existing question format', () {
      final g = Game.tryParse(quizJson('q1'))!;
      expect(g.mode, GameMode.structure);
      expect(g.type, GameTypes.quiz);
      final p = g.payload as QuizPayload;
      expect(p.options.map((o) => o.key), ['A', 'B']);
      expect((p.correct, p.maxScore), ('A', 1));
    });

    test('timeline, with or without dateLabel', () {
      final g = Game.tryParse(timelineJson('t1'))!;
      final p = g.payload as TimelinePayload;
      expect(p.items.map((i) => i.dateLabel), ['1901', '1902', '1903']);
      expect(p.maxScore, 3);
      expect(p.explanation, isNull);
      expect(g.verifiable, isFalse);
      final steps = Game.tryParse(timelineJson('t2', dates: false))!;
      expect(
        (steps.payload as TimelinePayload).items.map((i) => i.dateLabel),
        everyElement(isNull),
      );
    });

    test('unknown type is ignored, the rest of the list is kept', () {
      final list = Game.parseList([
        quizJson('a'),
        {...quizJson('b'), 'type': 'coalition'},
        timelineJson('c'),
      ]);
      expect(list.map((g) => g.id), ['a', 'c']);
    });

    test('invalid games are ignored without throwing', () {
      final bad = [
        {...quizJson('mode'), 'mode': 'autre'},
        {...quizJson('nodata')}..remove('data'),
        {
          ...quizJson('onechoice'),
          'data': {
            'prompt': 'x',
            'choices': {'A': 'seul'},
            'correct': 'A',
          },
        },
        {
          ...quizJson('badcorrect'),
          'data': {
            'prompt': 'x',
            'choices': {'A': 'a', 'B': 'b'},
            'correct': 'D',
          },
        },
        timelineJson('oneitem', n: 1),
        {
          ...timelineJson('dupes'),
          'data': {
            'title': 'T',
            'items': [
              {'id': '1', 'label': 'a'},
              {'id': '1', 'label': 'b'},
            ],
          },
        },
        'pas un objet',
      ];
      for (final b in bad) {
        expect(Game.tryParse(b), isNull, reason: '$b');
      }
      expect(Game.parseList(bad), isEmpty);
      expect(Game.parseList({'not': 'a list'}), isEmpty);
    });
  });

  test('filter by mode and tags (at least one common tag)', () {
    final games = Game.parseList([
      quizJson('senat'),
      quizJson('both', tags: ['senat', 'assemblee']),
      timelineJson('constit'),
      quizJson('lfi', mode: 'partis_politiques', tags: ['lfi']),
    ]);
    List<String> ids(String mode, List<String> tags) =>
        filterGames(games, mode: mode, tags: tags).map((g) => g.id).toList();
    expect(ids('structure_politique', ['senat']), ['senat', 'both']);
    expect(ids('structure_politique', ['assemblee', 'constitution']), [
      'both',
      'constit',
    ]);
    expect(ids('partis_politiques', ['senat']), isEmpty);
    expect(ids('partis_politiques', ['lfi', 'rn']), ['lfi']);
    expect(ids('structure_politique', []), isEmpty);
  });

  group('session', () {
    final games = Game.parseList([
      for (var i = 0; i < 12; i++) quizJson('q$i'),
      timelineJson('t', n: 5),
    ]);

    test('shuffle keeps every game exactly once', () {
      for (var seed = 0; seed < 20; seed++) {
        final s = GameSession.shuffle(games, random: Random(seed));
        expect(s.length, games.length);
        expect(s.map((g) => g.id).toSet(), games.map((g) => g.id).toSet());
      }
      final orders = {
        for (var seed = 0; seed < 5; seed++)
          GameSession.shuffle(
            games,
            random: Random(seed),
          ).map((g) => g.id).join(),
      };
      expect(orders.length, greaterThan(1));
    });

    test('progress counts games, stars add up across types', () {
      final s = GameSession(games, random: Random(3));
      expect((s.current, s.total, s.score), (1, 13, 0));
      expect(s.maxScore, 12 + 5);
      s.complete(1);
      s.complete(4);
      expect((s.current, s.score), (3, 5));
      for (var i = 0; i < 11; i++) {
        s.complete(0);
      }
      expect(s.finished, isTrue);
      s.complete(3);
      expect(s.score, 5);
    });
  });

  group('timeline rules', () {
    final items =
        (Game.tryParse(timelineJson('t', n: 4))!.payload as TimelinePayload)
            .items;

    test('shuffled order is never already right and keeps all items', () {
      for (var seed = 0; seed < 200; seed++) {
        final s = TimelineOrder.shuffled(items, random: Random(seed));
        expect(TimelineOrder.isRight(s, items), isFalse);
        expect(s.map((i) => i.id).toSet(), {'1', '2', '3', '4'});
      }
      final two = items.take(2).toList();
      for (var seed = 0; seed < 20; seed++) {
        expect(
          TimelineOrder.shuffled(two, random: Random(seed)).map((i) => i.id),
          ['2', '1'],
        );
      }
    });

    test('one star per well-placed item', () {
      final swapped = [items[1], items[0], items[2], items[3]];
      expect(TimelineOrder.score(swapped, items), 2);
      expect(TimelineOrder.score(items, items), 4);
      expect(TimelineOrder.ordinal(1), '1re');
      expect(TimelineOrder.ordinal(3), '3e');
    });
  });
}
