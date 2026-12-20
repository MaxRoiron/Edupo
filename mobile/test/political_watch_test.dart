import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/screens/political_watch_screen.dart';
import 'package:mobile/services/api_service.dart';

void main() {
  testWidgets('Relance manuelle visible et désactivée en attente', (t) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test-token'});
    var pending = false;
    const stamp = '2026-12-20T08:00:00Z';
    ApiService.setHttpClient(
      MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer test-token');
        if (request.method == 'POST') {
          expect(request.url.path, '/admin/law/resync-voted');
          pending = true;
          return http.Response('{"status":"queued"}', 202);
        }
        return http.Response(
          jsonEncode({
            'sources': {},
            'items': [],
            'editions': {'Jeux': 1},
            'laws': {
              'can_request': true,
              'feeds': {
                'sync': {'success_at': stamp, 'stale': false},
              },
              if (pending)
                'request': {'status': 'queued', 'requested_at': stamp},
            },
          }),
          200,
        );
      }),
    );
    await t.pumpWidget(const MaterialApp(home: PoliticalWatchScreen()));
    await t.pumpAndSettle();
    await t.tap(find.text('Collectes et publications'));
    await t.pumpAndSettle();
    final action = find.text('Relancer la collecte des lois');
    await t.ensureVisible(action);
    await t.tap(action);
    await t.pumpAndSettle();
    expect(pending, isTrue);
    expect(find.textContaining('Relance · En attente'), findsOneWidget);
    expect(
      t
          .widget<TextButton>(
            find.ancestor(of: action, matching: find.bySubtype<TextButton>()),
          )
          .onPressed,
      isNull,
    );
  });
  testWidgets('Veille privée, filtres et indisponibilité d’une source', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test-token'});
    const date = '2026-12-19T10:00:00Z';
    ApiService.setHttpClient(
      MockClient((request) async {
        expect(request.url.path, '/admin/political-watch');
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(
          jsonEncode({
            'updated_at': date,
            'sources': {
              'LCP': {'success_at': date},
              'Franceinfo': {'error': 'Timeout'},
            },
            'items': [
              for (final tag in ['retraits', 'alliances'])
                {
                  'source': 'LCP',
                  'title': 'Article sur les $tag',
                  'categories': [tag],
                  'published_at': date,
                  'url': 'https://lcp.fr/test',
                },
            ],
          }),
          200,
        );
      }),
    );
    await tester.pumpWidget(const MaterialApp(home: PoliticalWatchScreen()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Source indisponible'), findsOneWidget);
    expect(find.text('Article sur les retraits'), findsOneWidget);
    await tester.tap(find.text('Alliances'));
    await tester.pumpAndSettle();
    expect(find.text('Article sur les retraits'), findsNothing);
    expect(find.text('Article sur les alliances'), findsOneWidget);
  });
}
