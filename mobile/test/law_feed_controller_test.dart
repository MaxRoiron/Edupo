import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/models/law.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/services/law_feed_controller.dart';

http.Response page(int offset, {int count = 25, String label = 'mesure'}) =>
    http.Response(
      jsonEncode(
        List.generate(
          count,
          (index) => {
            'id': offset + index + 1,
            'title': 'Êtes-vous favorable à la $label ${offset + index} ?',
            'description': 'Résumé',
            'status': 'pending',
          },
        ),
      ),
      200,
    );

void main() {
  test(
    'Le 49.3 est fourni par le serveur sans scrutin ni recherche supplémentaire',
    () async {
      var calls = 0;
      ApiService.setHttpClient(
        MockClient((request) async {
          calls++;
          expect(request.url.queryParameters['group'], 'voted');
          return http.Response(
            jsonEncode([
              {
                'id': 8,
                'status': 'adopted',
                'stage': 'adoption_49_3',
                'stage_date': '2028-02-10',
              },
            ]),
            200,
          );
        }),
      );
      final feed = LawFeedController(cache: LawFeedCache());
      addTearDown(feed.dispose);
      await feed.select(group: 'voted');
      final law = feed.laws.single;
      expect(law.hasResults, isFalse);
      expect(law.voteDateLabel, isNull);
      expect(law.date, 'Adoption le 10 février 2028');
      expect(calls, 1);
    },
  );

  test('Une ordonnance est distincte du vote de ratification', () {
    final law = Law.fromJson({
      'id': 4,
      'status': 'ordinance',
      'stage_date': '2025-09-01',
    });
    expect(law.isVoted || law.isPending, false);
    expect(law.date, 'Ordonnance du 1 septembre 2025');
  });

  test(
    'Resuming revalidates the database without discarding paginated cards',
    () async {
      var changed = false;
      ApiService.setHttpClient(
        MockClient((request) async {
          final offset = int.parse(request.url.queryParameters['offset']!);
          return page(
            offset,
            label: changed ? 'nouvelle mesure' : 'mesure initiale',
          );
        }),
      );
      final feed = LawFeedController(cache: LawFeedCache());
      await feed.refresh();
      await feed.loadMore();
      final previous = feed.laws;
      changed = true;
      await feed.refresh(preservePosition: true);
      expect(feed.laws.length, 50);
      expect(identical(previous, feed.laws), isTrue);
      expect(feed.updatesAvailable, isTrue);
      await feed.refresh();
      expect(feed.laws.first.title, contains('nouvelle mesure'));
      feed.dispose();
    },
  );
  test('Rapid resumes are throttled, manual refresh always reads', () async {
    var calls = 0;
    ApiService.setHttpClient(
      MockClient((request) async {
        expect(request.method, 'GET');
        calls++;
        return page(0);
      }),
    );
    final feed = LawFeedController(cache: LawFeedCache());
    await feed.refresh();
    await feed.resume();
    expect(calls, 1);
    await feed.refresh();
    expect(calls, 2);
    feed.dispose();
  });

  test('A delayed search response cannot overwrite a newer query', () async {
    final slow = Completer<http.Response>();
    ApiService.setHttpClient(
      MockClient((request) async {
        if (request.url.queryParameters['q'] == 'ancien') return slow.future;
        return page(0, count: 1, label: 'nouvelle recherche');
      }),
    );
    final feed = LawFeedController(cache: LawFeedCache());
    final previous = feed.select(query: 'ancien');
    await feed.select(query: 'nouveau');
    slow.complete(page(0, label: 'ancienne recherche'));
    await previous;
    expect(feed.query, 'nouveau');
    expect(feed.laws.single.title, contains('nouvelle recherche'));
    feed.dispose();
  });

  test('Transient errors retry only reads', () async {
    var reads = 0;
    ApiService.setHttpClient(
      MockClient((request) async {
        reads++;
        return reads == 1 ? http.Response('', 503) : page(0);
      }),
    );
    final feed = LawFeedController(cache: LawFeedCache());
    await feed.refresh();
    expect(feed.laws.length, 25);
    expect(reads, 2);
    feed.dispose();
  });

  test(
    'Cached cards stay readable during revalidation and a network failure',
    () async {
      final cache = LawFeedCache();
      ApiService.setHttpClient(MockClient((_) async => page(0)));
      final first = LawFeedController(cache: cache);
      await first.refresh();
      first.dispose();
      final network = Completer<http.Response>();
      ApiService.setHttpClient(MockClient((_) => network.future));
      final reopened = LawFeedController(cache: cache);
      final revalidation = reopened.refresh();
      expect(reopened.laws.length, 25);
      expect(reopened.loading, isTrue);
      network.complete(http.Response('offline', 503));
      await revalidation;
      expect(reopened.laws.length, 25);
      expect(reopened.error, isNotNull);
      reopened.dispose();
    },
  );

  test(
    'Search caching stays bounded when many different queries are entered',
    () {
      final cache = LawFeedCache();
      const law = Law(
        id: '1',
        title: 'Question',
        description: '',
        category: 'Loi',
      );
      for (var index = 0; index < 30; index++) {
        cache.write('pending', 'query $index', [law]);
      }
      expect(cache.read('pending', 'query 0'), isNull);
      expect(cache.read('pending', 'query 22'), isNotNull);
      expect(cache.read('pending', 'query 29'), isNotNull);
    },
  );

  test(
    'An update arriving during scrolling does not replace visible cards',
    () async {
      var reads = 0;
      ApiService.setHttpClient(
        MockClient((_) async => page(0, label: 'lecture ${reads++}')),
      );
      final feed = LawFeedController(
        cache: LawFeedCache(),
        canApplyUpdate: () => false,
      );
      await feed.refresh();
      final original = feed.laws;
      await feed.refresh(preservePosition: true);
      expect(identical(original, feed.laws), isTrue);
      expect(feed.updatesAvailable, isTrue);
      feed.dispose();
    },
  );
}
