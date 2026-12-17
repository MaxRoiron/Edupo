import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/data/game_repository.dart';
import 'package:mobile/game/engines/game_registry.dart';
import 'package:mobile/game/models/game.dart';
import 'package:mobile/game/models/game_mode.dart';
import 'package:mobile/game/screens/game_home_screen.dart';
import 'package:mobile/game/session/game_session_screen.dart';

Map<String, dynamic> _quiz(String id, {Map<String, dynamic>? choices}) => {
  'id': id,
  'mode': 'structure_politique',
  'tags': ['t'],
  'type': 'quiz',
  'verifiable': true,
  'data': {
    'prompt': 'Question $id ?',
    'choices': choices ?? {'A': 'Oui $id', 'B': 'Non $id'},
    'correct': choices == null ? 'A' : 'C',
    'explanation': 'Explication $id.',
  },
};

final _timeline = {
  'id': 'frise',
  'mode': 'structure_politique',
  'tags': ['t'],
  'type': 'timeline',
  'verifiable': true,
  'data': {
    'title': 'Ma frise',
    'instruction': 'Remets dans l’ordre.',
    'items': [
      {'id': '1', 'label': 'Premier', 'dateLabel': '1958'},
      {'id': '2', 'label': 'Deuxième', 'dateLabel': '1962'},
    ],
  },
};

class _FakeRepo extends GameRepository {
  _FakeRepo(List<Object> json) : games = Game.parseList(json);
  final List<Game> games;
  @override
  Future<List<Game>> fetchGames({
    required String mode,
    required List<String> tags,
  }) async => games;
}

Future<void> _pump(WidgetTester t, GameRepository repo, {int seed = 0}) async {
  t.view.physicalSize = const Size(800, 2000);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: GameSessionScreen(
        mode: GameMode.structure,
        ids: const ['t'],
        repository: repo,
        random: Random(seed),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('home → themes → game (asset data)', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(const MaterialApp(home: GameHomeScreen()));
    await t.tap(find.text('Structure politique'));
    await t.pumpAndSettle();
    await t.tap(find.text('Constitution'));
    await t.pump();
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    // 5 quiz questions + 1 timeline + 2 groups games tagged "constitution".
    expect(find.text('1/8'), findsOneWidget);
  });

  testWidgets('quiz: answer, feedback, end, replay (unchanged)', (t) async {
    await _pump(t, _FakeRepo([_quiz('1'), _quiz('2')]));
    expect(find.text('1/2'), findsOneWidget);

    await t.tap(find.textContaining('Oui'));
    await t.pump();
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    expect(find.text('À RETENIR'), findsOneWidget);
    expect(find.text('1'), findsOneWidget); // star shown at validation
    await t.tap(find.text('Question suivante'));
    await t.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);

    await t.tap(find.textContaining('Non'));
    await t.pump();
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    await t.tap(find.text('Voir le résultat'));
    await t.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text(' / 2'), findsOneWidget);

    await t.tap(find.text('Rejouer'));
    await t.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
  });

  testWidgets('3 answers adapt automatically (A–C only)', (t) async {
    await _pump(
      t,
      _FakeRepo([
        _quiz('1', choices: {'A': 'a', 'B': 'b', 'C': 'c'}),
      ]),
    );
    expect(find.text('C'), findsOneWidget);
    expect(find.text('D'), findsNothing);
  });

  testWidgets('mixed session: quiz + timeline, stars add up', (t) async {
    // Seed 1 plays the timeline first.
    await _pump(t, _FakeRepo([_quiz('1'), _timeline]), seed: 1);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.text('Ma frise'), findsOneWidget);
    expect(find.text('PLUS ANCIEN'), findsOneWidget);

    // Two items are always shown swapped: both misplaced.
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    expect(find.text('1958'), findsOneWidget);
    expect(find.text('→ 1re'), findsOneWidget);
    expect(find.text('→ 2e'), findsOneWidget);
    await t.tap(find.text('Voir le bon ordre'));
    await t.pumpAndSettle();
    expect(find.text('→ 1re'), findsNothing);
    await t.tap(find.text('Continuer'));
    await t.pumpAndSettle();

    expect(find.text('2/2'), findsOneWidget);
    await t.tap(find.textContaining('Oui'));
    await t.pump();
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    await t.tap(find.text('Voir le résultat'));
    await t.pumpAndSettle();
    expect(find.text(' / 3'), findsOneWidget); // 1 quiz + 2 timeline items
  });

  testWidgets('unknown types never reach the session', (t) async {
    await _pump(
      t,
      _FakeRepo([
        {..._quiz('x'), 'type': 'clues'},
      ]),
    );
    expect(find.text('Aucun jeu pour cette sélection.'), findsOneWidget);
    expect(GameRegistry.defaults.supports('clues'), isFalse);
    expect(
      const GameRegistry({}).playable(Game.parseList([_quiz('y')])),
      isEmpty,
    );
  });
}
