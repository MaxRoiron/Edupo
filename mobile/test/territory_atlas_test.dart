import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/theme/app_theme.dart';
import 'package:mobile/widgets/territory_atlas.dart';

import 'support/atlas_assets.dart';

void main() {
  for (final (country, count) in [('fr', 18), ('us', 50)]) {
    test('atlas $country : une fiche complète par territoire', () {
      final prefix = 'assets/data/atlas/$country';
      final map = jsonDecode(File('$prefix-map.json').readAsStringSync());
      final areas = map['areas'] as List;
      final profiles =
          jsonDecode(File('$prefix-info.json').readAsStringSync()) as List;
      final ids = areas.map((area) => area['id'] as String).toSet();
      expect(areas, hasLength(count));
      expect(ids, hasLength(count));
      expect(profiles.map((p) => p['id']), unorderedEquals(ids));
      for (final profile in profiles) {
        final info = Map<String, String>.from(profile);
        for (final field in [
          'name',
          'capital',
          'leader',
          'role',
          'assembly',
          'structure',
          'fact',
        ]) {
          expect(
            info[field]?.trim(),
            isNotEmpty,
            reason: '${info['id']} $field',
          );
        }
        final source = Uri.parse(info['source']!);
        expect(source.scheme, 'https');
        expect(source.host, isNotEmpty);
        final verified = DateTime.parse(info['verified']!);
        expect(
          DateTime.parse(info['leaderVerified']!).isBefore(verified),
          isFalse,
        );
      }
    });
  }

  Finder byId(String id) => find.byKey(ValueKey(id));

  Future<void> show(
    WidgetTester tester,
    String country, {
    bool accessible = false,
  }) async {
    tester.view.physicalSize = Size(accessible ? 320 : 390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              disableAnimations: accessible,
              textScaler: TextScaler.linear(accessible ? 2 : 1),
            ),
            child: DefaultAssetBundle(
              bundle: AtlasAssets(),
              child: SingleChildScrollView(
                child: TerritoryAtlas(code: country),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // Points in the atlas coordinate system. Use a real tap, including for
  // islands where a touch on the frame should work as well as the polygon.
  Future<void> touch(WidgetTester tester, String country, Offset point) async {
    final map = tester.getRect(byId('atlas-$country'));
    await tester.tapAt(map.topLeft + point * (map.width / 1000));
    await tester.pump();
  }

  for (final (country, id, point) in [
    ('fr', '11', const Offset(396, 236)),
    ('us', 'TX', const Offset(427, 466)),
  ]) {
    testWidgets('un second appui sur $id rétablit la vue générale', (
      tester,
    ) async {
      await show(tester, country, accessible: country == 'us');
      final details = byId('atlas-$country-$id');
      await touch(tester, country, point);
      await tester.pumpAndSettle();
      expect(details, findsOneWidget);

      // Outside the highlighted shape, keep the current selection.
      await touch(tester, country, const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(details, findsOneWidget);

      // Both selected shapes cover the centre after the zoom.
      await tester.tap(byId('atlas-$country'));
      await tester.pumpAndSettle();
      expect(details, findsNothing);
      expect(byId('atlas-$country-reset'), findsNothing);
      await touch(tester, country, point);
      await tester.pumpAndSettle();
      expect(details, findsOneWidget);
    });
  }

  testWidgets('région, zoom progressif, retour et encart ultramarin', (
    tester,
  ) async {
    await show(tester, 'fr');
    await touch(tester, 'fr', const Offset(396, 236));
    expect(byId('atlas-fr-11'), findsOneWidget);
    expect(find.text('Paris'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 110));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    await tester.tap(byId('atlas-fr-reset'));
    await tester.pumpAndSettle();
    expect(byId('atlas-fr-11'), findsNothing);
    await touch(tester, 'fr', const Offset(891, 145));
    await tester.pumpAndSettle();
    expect(find.text('Basse-Terre'), findsOneWidget);
    expect(find.text('Voir la source'), findsOneWidget);
  });

  testWidgets('État et îles, petit écran, texte agrandi, mouvement réduit', (
    tester,
  ) async {
    await show(tester, 'us', accessible: true);
    await touch(tester, 'us', const Offset(427, 466));
    await tester.pump();
    expect(byId('atlas-us-TX'), findsOneWidget);
    expect(find.text('Austin'), findsOneWidget);
    await tester.tap(byId('atlas-us-reset'));
    await tester.pumpAndSettle();
    await touch(tester, 'us', const Offset(270, 680));
    await tester.pumpAndSettle();
    expect(find.text('Honolulu'), findsOneWidget);
    await tester.tap(byId('atlas-us-list'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alaska').last);
    await tester.pumpAndSettle();
    expect(find.text('Juneau'), findsOneWidget);
    expect(find.text('Honolulu'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
