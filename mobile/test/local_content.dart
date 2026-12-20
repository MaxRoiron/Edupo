// Opt-in smoke test. Reads public endpoints only, with no account or sync.
// flutter test --no-pub --dart-define=API_BASE_URL=http://127.0.0.1:8000 test/local_content.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/law.dart';
import 'package:mobile/models/assembly_result.dart';
import 'package:mobile/models/legal_snapshot.dart';
import 'package:mobile/game/data/catalog_game_repository.dart';
import 'package:mobile/repositories/structure_repository.dart';
import 'package:mobile/services/api_config.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/services/law_feed_controller.dart';

void main() {
  test(
    'Local public data, API pagination and mobile classification',
    () async {
      expect(Uri.parse(ApiConfig.baseUrl).host, '127.0.0.1');
      expect((await ApiService.getLegalCatalog()).data, equals(bundledLegal));
      final games = await ApiService.getGameCatalog();
      expect(GameEdition.parse(games.data)?.games, isNotEmpty);
      final catalog = await ApiService.getPoliticalCatalog();
      final edition = jsonDecode(
        File('assets/data/political_parties_2027.json').readAsStringSync(),
      );
      expect(catalog.data, equals(edition));
      final institutions = await ApiService.getInstitutionCatalog();
      expect(institutions.success, isTrue);
      final atlas = StructureCatalog.parse(institutions.data!);
      expect(atlas.countries.map((c) => c.territories!.length), [18, 50]);
      debugPrint(
        'Institutions • révision ${atlas.revision}, ${atlas.countries.length} pays',
      );
      final feed = LawFeedController(cache: LawFeedCache());
      addTearDown(feed.dispose);
      final rawIds = <String>{};
      final displayed = <Law>[];
      for (final group in ['pending', 'voted', 'ordinances']) {
        var offset = 0;
        while (true) {
          final response = await ApiService.getAllLaws(
            group: group,
            offset: offset,
            limit: 200,
          );
          expect(response.success, isTrue, reason: response.message);
          expect(response.partialFeed, isFalse);
          final page = response.data!['list'] as List;
          for (final row in page) {
            expect(rawIds.add(row['id'].toString()), isTrue);
          }
          offset += page.length;
          if (page.length < 200) break;
        }
        if (group == feed.group) {
          await feed.refresh();
        } else {
          await feed.select(group: group);
        }
        expect(feed.error, isNull);
        while (feed.hasMore) {
          final before = feed.laws.length;
          await feed.loadMore();
          expect(feed.error, isNull);
          expect(feed.laws.length, greaterThan(before));
        }
        debugPrint('$group API=$offset mobile=${feed.laws.length}');
        expect(
          feed.laws.every(
            (law) => switch (group) {
              'pending' => law.isPending,
              'ordinances' => law.status == 'ordinance' && !law.hasResults,
              _ => law.isVoted,
            },
          ),
          isTrue,
        );
        displayed.addAll(feed.laws);
      }
      expect(displayed.map((l) => l.id), unorderedEquals(rawIds));
      final ballots = <String>{
        for (final law in displayed) ...[
          if (law.hasResults) law.scrutinId!,
          for (final reading in law.readings) reading.id,
        ],
      };
      expect(ballots, isNotEmpty);
      for (final law in displayed.where((l) => l.stage == 'adoption_49_3')) {
        expect(law.voteDate, isNull);
        expect(law.hasResults, isFalse);
      }
      Map<String, int> counts(List rows) {
        final result = <String, int>{};
        for (final row in rows) {
          final key = "${row['organeRef']}|${row['position']}";
          result[key] = (result[key] ?? 0) + 1;
        }
        return result;
      }

      int fullSize = 0, compactSize = 0;
      for (final id in ballots) {
        final result = await ApiService.getAssemblyVotes(id);
        expect(result.success, isTrue, reason: id);
        final summary = result.data!['summary'];
        final seats = result.data!['votes'] as List;
        final compact = await ApiService.getAssemblyVotes(id, compact: true);
        expect(compact.success, isTrue, reason: id);
        expect(compact.data!.containsKey('votes'), isFalse);
        final model = AssemblyResult.fromJson(compact.data!);
        expect(model.summary, summary, reason: id);
        expect(counts(model.seats), counts(seats), reason: id);
        fullSize += utf8.encode(jsonEncode(result.data)).length;
        compactSize += utf8.encode(jsonEncode(compact.data)).length;
        expect(seats.length, summary['totalSeats'], reason: id);
        expect(
          summary['pour'] + summary['contre'] + summary['abstentions'],
          summary['votants'],
          reason: id,
        );
        if (id == ballots.first) debugPrint('$id $summary');
      }
      debugPrint(
        '${ballots.length} scrutins contrôlés • JSON $fullSize → $compactSize octets',
      );
      for (final group in ['pending', 'voted']) {
        await feed.select(group: group, query: '2027');
        expect(feed.error, isNull);
        final budgets = feed.laws.where(
          (l) =>
              l.officialTitle.startsWith('Projet de loi de financ') &&
              l.officialTitle.endsWith('pour 2027'),
        );
        debugPrint(
          '$group • recherche budgets 2027 : ${budgets.map((l) => l.statusLabel)}',
        );
        expect(budgets, hasLength(group == 'pending' ? 0 : 2));
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
