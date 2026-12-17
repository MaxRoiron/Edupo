import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/screens/saved_laws_screen.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/theme/app_theme.dart';

void main() {
  testWidgets('Account library filters favorites and archives', (tester) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'test-token'});
    ApiService.setHttpClient(
      MockClient((request) async {
        final collection = request.url.queryParameters['collection'];
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response(
          jsonEncode([
            {
              'law_id': collection == 'favorites' ? 1 : 2,
              'title': collection == 'favorites'
                  ? 'Loi favorite'
                  : 'Loi archivée',
              'short_title': null,
              'category': 'Éducation',
              'status': 'pending',
              'is_active': true,
              'favorite': collection == 'favorites',
              'archived': collection == 'archives',
              'updated_at': '2026-11-10T10:00:00',
            },
          ]),
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.lightTheme, home: const SavedLawsScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Loi favorite'), findsOneWidget);
    await tester.tap(find.text('Archives'));
    await tester.pumpAndSettle();
    expect(find.text('Loi favorite'), findsNothing);
    expect(find.text('Loi archivée'), findsOneWidget);
  });
}
