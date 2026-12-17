import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/engines/game_registry.dart';
import 'package:mobile/game/engines/groups/groups_game.dart';
import 'package:mobile/game/models/game.dart';
import 'package:mobile/game/models/reliability.dart';

GroupsPayload _asset(String id) {
  final list = jsonDecode(File('assets/games/groups.json').readAsStringSync());
  return Game.parseList(list).firstWhere((g) => g.id == id).payload
      as GroupsPayload;
}

const _seed = 7;

Future<List<int>> _pump(
  WidgetTester t,
  GroupsPayload p, {
  Size size = const Size(320, 640),
}) async {
  _current = p;
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final done = <int>[];
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: GroupsGame(
          payload: p,
          reliability: Reliability.green,
          random: Random(_seed),
          info: GamePlayInfo(
            current: 1,
            total: 4,
            score: 0,
            onCompleted: done.add,
            onClose: () {},
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  return done;
}

/// Pile order, as shuffled by the game.
List<GroupItem> _pileOrder(GroupsPayload p) =>
    [...p.items]..shuffle(Random(_seed));

int _groupOf(GroupsPayload p, GroupItem item) =>
    p.groups.indexWhere((g) => g.items.contains(item));

late GroupsPayload _current;

Future<void> _tapZone(WidgetTester t, int z) async {
  await t.tap(find.text(_current.groups[z].name));
  await t.pumpAndSettle();
}

/// Sends every pile card to `zoneFor(real group)`.
Future<void> _fill(
  WidgetTester t,
  GroupsPayload p,
  int Function(int group) zoneFor,
) async {
  for (final item in _pileOrder(p)) {
    await _tapZone(t, zoneFor(_groupOf(p, item)));
  }
}

void main() {
  final cases = {
    '16 concepts / 4 groups': _asset('institutions-groups-001'),
    '6 concepts / 2 groups': _asset('pouvoirs-groups-001'),
    '3 groups': _asset('anciens-noms-groups-001'),
  };

  for (final MapEntry(key: name, value: p) in cases.entries) {
    testWidgets('320×640, $name: fits without scroll, full game', (t) async {
      final done = await _pump(t, p);
      expect(t.takeException(), isNull);
      expect(find.byType(Scrollable), findsNothing);
      expect(find.text('${p.items.length} restants'), findsOneWidget);
      expect(find.text('Valider'), findsNothing);
      for (final g in p.groups) {
        expect(find.text(g.name), findsOneWidget); // named from the start
      }

      await _fill(t, p, (g) => g);
      expect(t.takeException(), isNull);
      expect(find.byType(Scrollable), findsNothing);
      final validate = find.text('Valider');
      expect(t.getBottomLeft(validate).dy, lessThanOrEqualTo(640));
      for (final item in p.items) {
        expect(find.text(item.label), findsOneWidget);
      }
      await t.tap(validate);
      await t.pumpAndSettle();
      expect(find.text('Voir la solution'), findsNothing);
      await t.tap(find.text('Continuer'));
      expect(done, [p.items.length]);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('a full group still accepts; Valider waits for exact counts', (
    t,
  ) async {
    final p = cases['6 concepts / 2 groups']!;
    await _pump(t, p);
    for (var i = 0; i < 4; i++) {
      await _tapZone(t, 0);
    }
    expect(find.text('4/3'), findsOneWidget);
    expect(find.text('2 restants'), findsOneWidget);
    await _tapZone(t, 1);
    await _tapZone(t, 1);
    // Pile empty, counts 4/3 and 2/3: Valider shown but disabled.
    expect(
      find.text('Chaque groupe doit avoir son nombre exact de cartes.'),
      findsOneWidget,
    );
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    expect(find.text('Voir la solution'), findsNothing);
    expect(find.text('Continuer'), findsNothing);

    // Move one concept from group 1 to group 2: now valid.
    final pill = find
        .descendant(
          of: find.bySemanticsLabel(
            RegExp('^${RegExp.escape(p.groups[0].name)}'),
          ),
          matching: find.byType(Text),
        )
        .at(2);
    await t.tap(pill);
    await t.pump();
    await _tapZone(t, 1);
    expect(find.text('3/3'), findsNWidgets(2));
    expect(
      find.text('Chaque groupe doit avoir son nombre exact de cartes.'),
      findsNothing,
    );
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    expect(
      find.text('Continuer').evaluate().isNotEmpty ||
          find.text('Voir la solution').evaluate().isNotEmpty,
      isTrue,
    );
  });

  testWidgets('wrong answers: colours, solution, explanation, score', (
    t,
  ) async {
    final p = cases['3 groups']!;
    final done = await _pump(t, p);
    // Swap one concept of group 0 with one of group 1.
    final order = _pileOrder(p);
    final a = p.groups[0].items.first, b = p.groups[1].items.first;
    for (final item in order) {
      final g = _groupOf(p, item);
      await _tapZone(t, item == a ? 1 : (item == b ? 0 : g));
    }
    await t.tap(find.text('Valider'));
    await t.pumpAndSettle();
    expect(find.text(p.explanation!), findsNothing);
    await t.tap(find.text('Voir la solution'));
    await t.pumpAndSettle();
    expect(find.text(p.explanation!), findsOneWidget);
    await t.tap(find.text('Continuer'));
    expect(done, [p.items.length - 2]);
  });

  testWidgets('tap a placed concept, then a zone, to move it', (t) async {
    final p = cases['6 concepts / 2 groups']!;
    await _pump(t, p);
    final first = _pileOrder(p).first;
    await _tapZone(t, 0);
    await t.tap(find.text(first.label));
    await t.pump();
    await _tapZone(t, 1);
    expect(find.text('0/3'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('drag the pile card into a zone', (t) async {
    final p = cases['6 concepts / 2 groups']!;
    await _pump(t, p);
    final label = _pileOrder(p).first.label;
    final g = await t.startGesture(t.getCenter(find.text(label)));
    await t.pump();
    for (var i = 0; i < 12; i++) {
      await g.moveTo(
        Offset.lerp(
          t.getCenter(find.text(label).first),
          t.getCenter(find.text(p.groups[1].name)) + const Offset(0, 80),
          (i + 1) / 12,
        )!,
      );
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pumpAndSettle();
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('5 restants'), findsOneWidget);
  });
}
