import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/engines/game_registry.dart';
import 'package:mobile/game/engines/timeline/timeline_game.dart';
import 'package:mobile/game/models/game.dart';
import 'package:mobile/game/models/reliability.dart';

TimelinePayload _payload({bool dates = true, String? explanation}) =>
    TimelinePayload.fromJson({
      'title': 'Les grandes étapes',
      'instruction': 'Remets ces événements dans l’ordre chronologique.',
      'items': [
        for (var i = 1; i <= 5; i++)
          {
            'id': '$i',
            'label':
                'Événement numéro $i, avec un intitulé assez long pour '
                'passer sur plusieurs lignes',
            if (dates) 'dateLabel': '${1950 + i}',
          },
      ],
      'explanation': ?explanation,
    });

Future<List<int>> _pump(
  WidgetTester t,
  TimelinePayload p, {
  Size size = const Size(420, 1600),
  int seed = 4,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final completed = <int>[];
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TimelineGame(
          payload: p,
          reliability: Reliability.green,
          random: Random(seed),
          info: GamePlayInfo(
            current: 1,
            total: 3,
            score: 2,
            onCompleted: completed.add,
            onClose: () {},
          ),
        ),
      ),
    ),
  );
  return completed;
}

void main() {
  testWidgets('validate reveals, scores one star per right card', (t) async {
    final p = _payload(explanation: 'Une explication.');
    final completed = await _pump(t, p);
    final expected = TimelineOrder.score(
      TimelineOrder.shuffled(p.items, random: Random(4)),
      p.items,
    );
    expect(find.text('Valider'), findsOneWidget);
    expect(find.byIcon(Icons.drag_indicator_rounded), findsNWidgets(5));
    expect(find.text('1951'), findsNothing);

    await t.tap(find.text('Valider'));
    await t.pump(const Duration(milliseconds: 100));
    // Cascade: the first card is being revealed, not yet the last.
    await t.pumpAndSettle();
    for (var y = 1951; y <= 1955; y++) {
      expect(find.text('$y'), findsOneWidget);
    }
    expect(find.byIcon(Icons.drag_indicator_rounded), findsNothing);
    expect(find.textContaining('→ '), findsNWidgets(5 - expected));
    expect(find.text('${2 + expected}'), findsOneWidget); // header stars
    expect(find.text('Une explication.'), findsNothing);

    await t.tap(find.text('Voir le bon ordre'));
    await t.pumpAndSettle();
    expect(find.text('Une explication.'), findsOneWidget);
    // Cards now in the right order, top to bottom.
    final ys = [
      for (var y = 1951; y <= 1955; y++) t.getTopLeft(find.text('$y')).dy,
    ];
    expect(ys, [...ys]..sort());

    await t.tap(find.text('Continuer'));
    expect(completed, [expected]);
  });

  testWidgets('without dates the step number is shown', (t) async {
    await _pump(t, _payload(dates: false));
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    for (var i = 1; i <= 5; i++) {
      expect(find.text('Étape $i'), findsOneWidget);
    }
  });

  testWidgets('dragging by the handle reorders the cards', (t) async {
    await _pump(t, _payload());
    String firstLabel() =>
        (t.widgetList<Text>(find.textContaining('Événement numéro')).first)
            .data!;
    final before = firstLabel();
    final handle = find.byIcon(Icons.drag_indicator_rounded).first;
    final g = await t.startGesture(t.getCenter(handle));
    await t.pump(const Duration(milliseconds: 50));
    for (var i = 0; i < 10; i++) {
      await g.moveBy(const Offset(0, 40));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(firstLabel(), isNot(before));
  });

  testWidgets('320 px wide: scrolls, no overflow, button stays visible', (
    t,
  ) async {
    await _pump(t, _payload(), size: const Size(320, 568));
    expect(t.takeException(), isNull);
    final button = find.text('Valider');
    expect(t.getBottomLeft(button).dy, lessThanOrEqualTo(568));
    await t.tap(button);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('Continuer').hitTestable(), findsOneWidget);
  });
}
