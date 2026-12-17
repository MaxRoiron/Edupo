import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/screens/my_votes_screen.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  testWidgets('Weekly recap never assigns an unknown historical vote a date', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test-token'});
    ApiService.setHttpClient(
      MockClient((request) async {
        expect(request.url.path, '/me/votes');
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(
          jsonEncode([
            {
              'law_id': 7,
              'title': 'La loi sans date',
              'short_title': null,
              'category': 'Éducation',
              'status': 'pending',
              'activity_at': '2026-10-06T00:00:00',
              'is_active': true,
              'position': 'pour',
              'voted_at': null,
              'assembly': null,
            },
          ]),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const MyVotesScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('La loi sans date'), findsOneWidget);
    await tester.tap(find.text('Cette semaine'));
    await tester.pumpAndSettle();
    expect(find.text('La loi sans date'), findsNothing);
    expect(find.text('Aucun vote cette semaine.'), findsOneWidget);
    expect(find.textContaining('anciens votes sans date'), findsOneWidget);
  });
}
