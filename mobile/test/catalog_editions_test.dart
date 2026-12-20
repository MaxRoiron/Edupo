import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/data/catalog_game_repository.dart';
import 'package:mobile/game/data/game_snapshot.dart';
import 'package:mobile/models/legal_snapshot.dart';
import 'package:mobile/repositories/legal_repository.dart';
import 'package:mobile/models/assembly_result.dart';
import 'package:mobile/services/api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> gamesFixture() => <String, dynamic>{
  'schemaVersion': 1,
  'revision': bundledGamesRevision,
  'topics': bundledTopics.map((t) => t.toJson()).toList(),
  'packs': {
    for (final file in Directory(
      'assets/games',
    ).listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
      file.path: jsonDecode(file.readAsStringSync()),
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Une nouvelle édition est conservée après une réponse invalide',
    () async {
      final repo = CatalogGameRepository();
      final games = gamesFixture()..['revision'] = bundledGamesRevision + 1;
      games['topics'].first['label'] = 'Nouvelle édition';
      ApiService.setHttpClient(
        MockClient(
          (request) async => request.url.path == '/catalog/games'
              ? http.Response(
                  jsonEncode(games),
                  200,
                  headers: {'content-type': 'application/json; charset=utf-8'},
                )
              : http.Response('{}', 503),
        ),
      );
      await repo.refresh();
      expect((await repo.getTopics()).first.label, 'Nouvelle édition');
      games['revision']++;
      games['packs'] = {};
      await repo.refresh();
      expect((await repo.getTopics()).first.label, 'Nouvelle édition');
      expect(await repo.loadAll(), isNotEmpty);
    },
  );

  test('Une édition de jeux invalide ne remplace pas le catalogue', () {
    final games = gamesFixture();
    final edition = GameEdition.parse(games)!;
    expect(edition.games, isNotEmpty);
    final pack = (games['packs'] as Map).values.first as List;
    pack.add(pack.first);
    expect(GameEdition.parse(games), isNull);
    pack.last = {'type': 'unsupported'};
    expect(GameEdition.parse(games), isNull);
  });

  test(
    'Refus de consentement si la version demandée est indisponible',
    () async {
      ApiService.setHttpClient(
        MockClient(
          (r) async => http.Response(
            jsonEncode(bundledLegal),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ),
        ),
      );
      expect(await LegalEdition.forVersion('2030-01-01'), isNull);
      expect(LegalEdition.parse({...bundledLegal, 'sections': {}}), isNull);
    },
  );

  test('Décompte partiel rejeté avant le dessin de l’hémicycle', () {
    expect(
      () => AssemblyResult.fromJson({
        'summary': {
          'totalSeats': 577,
          'pour': 1,
          'contre': 0,
          'abstentions': 0,
          'seatsWithoutVote': 576,
        },
        'groups': [],
      }),
      throwsFormatException,
    );
  });
}
