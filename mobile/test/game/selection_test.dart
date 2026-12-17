import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/screens/party_select_screen.dart';
import 'package:mobile/game/screens/topic_select_screen.dart';

void main() {
  testWidgets('topics: multi-select, counter and validate', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    List<String>? started;
    await t.pumpWidget(
      MaterialApp(home: TopicSelectScreen(onStart: (ids) => started = ids)),
    );
    await t.pumpAndSettle();
    expect(find.text('Aucun sélectionné'), findsOneWidget);
    await t.tap(find.text('Constitution'));
    await t.tap(find.text('Sénat'));
    await t.pump();
    expect(find.text('2 sélectionnés'), findsOneWidget);
    await t.tap(find.text('Sénat'));
    await t.pump();
    expect(find.text('1 sélectionné'), findsOneWidget);
    await t.tap(find.text('Valider'));
    expect(started, ['constitution']);
  });

  testWidgets('parties: lists parties and validates selection', (t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    List<String>? started;
    await t.pumpWidget(
      MaterialApp(home: PartySelectScreen(onStart: (ids) => started = ids)),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('La France insoumise'));
    await t.pump();
    await t.tap(find.text('Valider'));
    expect(started, ['lfi']);
  });
}
