import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/repositories/structure_repository.dart';
import 'package:mobile/screens/structure_screen.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/widgets/territory_atlas.dart';

import 'support/atlas_assets.dart';

Map<String, dynamic> catalog() =>
    jsonDecode(File('../backend/catalog/institutions.json').readAsStringSync());

void main() {
  test('Le catalogue du serveur correspond aux deux cartes embarquées', () {
    final result = StructureCatalog.parse(catalog());
    for (final country in result.countries) {
      final map = jsonDecode(
        File('assets/data/atlas/${country.code}-map.json').readAsStringSync(),
      );
      expect(
        country.territories!.map((t) => t['id']),
        unorderedEquals([for (final a in map['areas']) a['id']]),
      );
    }
  });

  testWidgets(
    'Une édition valide remplace les fiches et résiste à un catalogue invalide ou ancien',
    (tester) async {
      final edition = catalog();
      edition["revision"] = StructureCatalog.bundled.revision + 1;
      final fr = edition['countries'].first;
      fr['headline'] = 'Nouvelle fiche civique';
      fr['territories'][0]['leader'] = 'Nouveau nom';
      int calls = 0;
      Object? saved;
      final repository = StructureRepository(
        readCache: () async => saved,
        writeCache: (value) async {
          saved = value;
        },
      );
      ApiService.setHttpClient(
        MockClient((request) async {
          calls++;
          expect(request.url.path, '/catalog/institutions');
          expect(request.headers.containsKey('Authorization'), isFalse);
          return http.Response.bytes(
            utf8.encode(jsonEncode(edition)),
            200,
            headers: {'Content-Type': 'application/json; charset=utf-8'},
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultAssetBundle(
            bundle: AtlasAssets(),
            child: StructureScreen(repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Nouvelle fiche civique'), findsOneWidget);
      expect(
        tester
            .widget<TerritoryAtlas>(find.byType(TerritoryAtlas).first)
            .profiles!
            .first['leader'],
        'Nouveau nom',
      );
      fr['headline'] = 'Édition refusée';
      for (final revision in [edition['revision'], edition['revision'] + 1]) {
        if (revision != edition['revision']) fr['quizzes'][0]['correct'] = 999;
        edition['revision'] = revision;
        await tester.tap(find.byTooltip('Actualiser les institutions'));
        await tester.pumpAndSettle();
        expect(find.text('Nouvelle fiche civique'), findsOneWidget);
      }
      expect(calls, 3);
      final offline = await repository.editions(0).first;
      expect(offline.countries.first.headline, 'Nouvelle fiche civique');
      expect(tester.takeException(), isNull);
    },
  );
}
