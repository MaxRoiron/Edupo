import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/models/game_mode.dart';
import 'package:mobile/game/screens/game_home_screen.dart';

void main() {
  // Real font: the default test font (Ahem) draws wide square glyphs that
  // would hide a face shrinking to its text.
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/fonts/Manrope.ttf'))).load();
  });

  testWidgets('tapping a dossier opens it directly, no validate button', (
    t,
  ) async {
    final chosen = <GameMode>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GameHomeScreen(onValidate: chosen.add)),
      ),
    );
    expect(find.text('Développe ta connaissance politique'), findsOneWidget);
    expect(find.text('Valider'), findsNothing);

    await t.tap(find.text('Partis politiques'));
    await t.tap(find.text('Structure politique'));
    expect(chosen, [GameMode.parties, GameMode.structure]);
  });

  for (final size in const [Size(360, 800), Size(430, 932), Size(1200, 800)]) {
    testWidgets('both dossier faces match and fill their card at $size', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GameHomeScreen(onValidate: (_) {})),
        ),
      );

      Size face(String title) => t.getSize(
        find
            .ancestor(of: find.text(title), matching: find.byType(DecoratedBox))
            .first,
      );
      Size edge(String title) => t.getSize(
        find.ancestor(of: find.text(title), matching: find.byType(Stack)).first,
      );

      const a = 'Structure politique', b = 'Partis politiques';
      expect(face(a), face(b));
      expect(face(a), edge(a));
      expect(face(b), edge(b));
      expect(t.takeException(), isNull);
    });
  }
}
