import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/game/data/game_repository.dart';
import 'package:mobile/game/data/local_game_repository.dart';
import 'package:mobile/game/engines/game_registry.dart';
import 'package:mobile/game/models/game.dart';
import 'package:mobile/game/models/game_mode.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const repo = LocalGameRepository();

  test('every game of assets/games parses and is playable', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files = manifest.listAssets().where(
      (p) => p.startsWith('assets/games/') && p.endsWith('.json'),
    );
    var raw = 0;
    for (final f in files) {
      raw += (jsonDecode(await rootBundle.loadString(f)) as List).length;
    }
    final all = await repo.loadAll();
    expect(all.length, raw, reason: 'no game silently dropped');
    expect(all.map((g) => g.id).toSet().length, all.length);
    expect(GameRegistry.defaults.playable(all).length, all.length);
  });

  test(
    'Toutes les formations du catalogue sont proposées dans les jeux',
    () async {
      final data = jsonDecode(
        await rootBundle.loadString('assets/data/political_parties_2027.json'),
      );
      final parties = await repo.getParties();
      expect(
        parties.map((p) => p.id),
        unorderedEquals((data['parties'] as List).map((p) => p['id'])),
      );
    },
  );

  test('tags reuse the ids of the selection screens', () async {
    final topics = {for (final t in await repo.getTopics()) t.id};
    final parties = {for (final p in await repo.getParties()) p.id};
    for (final g in await repo.loadAll()) {
      final known = g.mode == GameMode.structure ? topics : parties;
      expect(g.tags, isNotEmpty, reason: g.id);
      expect(known.containsAll(g.tags), isTrue, reason: '${g.id} ${g.tags}');
    }
  });

  test(
    'every topic and party has quiz questions; every party a timeline',
    () async {
      for (final t in await repo.getTopics()) {
        final gs = await repo.fetchGames(
          mode: GameMode.structure.id,
          tags: [t.id],
        );
        expect(
          gs.where((g) => g.type == GameTypes.quiz).length,
          inInclusiveRange(4, 5),
          reason: t.id,
        );
      }
      for (final p in await repo.getParties()) {
        final gs = await repo.fetchGames(
          mode: GameMode.parties.id,
          tags: [p.id],
        );
        expect(
          gs.where((g) => g.type == GameTypes.quiz).length,
          inInclusiveRange(4, 5),
          reason: p.id,
        );
        final timelines = gs.where((g) => g.type == GameTypes.timeline);
        expect(timelines, isNotEmpty, reason: p.id);
        expect(timelines.every((g) => !g.verifiable), isTrue, reason: p.id);
      }
    },
  );

  test('structure timelines carry the requested data', () async {
    Future<TimelinePayload> one(String tag) async =>
        (await repo.fetchGames(
              mode: GameMode.structure.id,
              tags: [tag],
            )).firstWhere((g) => g.type == GameTypes.timeline).payload
            as TimelinePayload;

    final v = await one('constitution');
    expect(v.title, 'Les grandes étapes de la Ve République');
    expect(v.items.map((i) => i.dateLabel), [
      '1958',
      '1962',
      '1974',
      '2000',
      '2008',
    ]);
    final f = await one('republique');
    expect(f.items.map((i) => i.dateLabel), [
      '1789',
      '1792',
      '1848',
      '1879',
      '1905',
      '1944',
    ]);
    final loi = await one('parcours-loi');
    expect(loi.items.length, 7);
    expect(loi.items.every((i) => i.dateLabel == null), isTrue);
    expect(loi.items.last.label, 'Publication au Journal officiel');
  });

  test('groups games carry the requested data', () async {
    final gs = [
      for (final g in await repo.loadAll())
        if (g.payload case final GroupsPayload p) (g, p),
    ];
    final (qui, quiP) = gs.firstWhere((e) => e.$2.title == 'Qui fait quoi ?');
    expect(qui.tags, ['assemblee', 'senat', 'executif', 'constitution']);
    expect(quiP.groups.map((g) => g.items.length), [4, 4, 4, 4]);
    expect(
      quiP.groups[1].items.last.label,
      'Représente les collectivités territoriales',
    );
    final pouvoirs = gs.firstWhere((e) => e.$2.groups.length == 2);
    expect(pouvoirs.$1.tags, ['republique', 'constitution']);
    expect(pouvoirs.$2.groups.map((g) => g.name), [
      'Pouvoir législatif',
      'Pouvoir exécutif',
    ]);
    final partis = gs.where((e) => e.$1.mode == GameMode.parties);
    expect(partis.length, 2);
    expect(partis.every((e) => !e.$1.verifiable), isTrue);
  });

  test('default repository is the local one', () {
    expect(GameRepository.instance, isA<LocalGameRepository>());
  });
}
