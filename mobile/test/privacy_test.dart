import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/models/law.dart';
import 'package:mobile/models/legal_snapshot.dart';
import 'package:mobile/screens/law_detail_screen.dart';
import 'package:mobile/screens/privacy_screen.dart';
import 'package:mobile/services/api_config.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/services/auth_service.dart';

void main() {
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({'access_token': 'test'}),
  );
  test('Une URL de développement ne peut pas servir à la publication', () {
    expect(ApiConfig.validProductionUrl('https://api.example.org'), isTrue);
    for (final value in [
      '',
      'https://localhost',
      'http://api.example.org',
      'https://127.0.0.1:8000',
    ]) {
      expect(ApiConfig.validProductionUrl(value), isFalse);
    }
  });
  test(
    'Le statut HTTP est préservé et un 401 ferme la session sur le vote',
    () async {
      ApiService.setHttpClient(
        MockClient((r) async => http.Response('expired', 401)),
      );
      expect((await ApiService.saveLawVote('1', 'pour')).statusCode, 401);
      expect(await AuthService.isLoggedIn(), false);
      ApiService.setHttpClient(
        MockClient((r) async => http.Response('{}', 404)),
      );
      expect((await ApiService.getAssemblyVotes('VTAN')).statusCode, 404);
    },
  );
  testWidgets('Aucun choix envoyé avant consentement explicite', (t) async {
    final writes = <String>[];
    ApiService.setHttpClient(
      MockClient((r) async {
        if (r.method == 'PUT') writes.add(r.url.path);
        if (r.url.path == '/me/consents') {
          return http.Response(
            '{"opinions":false,"version":"2026-12-20"}',
            200,
          );
        }
        if (r.url.path == '/catalog/legal') {
          return http.Response(
            jsonEncode({
              ...bundledLegal,
              'version': '2026-12-20',
              'sections': {
                ...bundledLegal['sections'] as Map,
                'Opinions politiques': 'Nouveau texte à lire',
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (r.url.path == '/me/consents/opinions') {
          expect(jsonDecode(r.body)['version'], '2026-12-20');
        }
        return http.Response('{}', 200);
      }),
    );
    await t.pumpWidget(
      const MaterialApp(
        home: LawDetailScreen(
          law: Law(
            id: '1',
            title: 'Loi',
            description: 'Test',
            category: 'Essai',
            status: 'pending',
          ),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    Future<void> tap(String label) async {
      await t.ensureVisible(find.text(label));
      await t.tap(find.text(label));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    await tap('Voter Pour');
    expect(find.text('Nouveau texte à lire'), findsOneWidget);
    await tap('Annuler');
    expect(writes, isEmpty);
    await tap('Voter Pour');
    await tap('J’accepte le traitement de mes avis');
    expect(writes, ['/me/consents/opinions', '/law/1/my-vote']);
  });
  testWidgets('Retrait explicite et suppression du compte avec confirmation', (
    t,
  ) async {
    final writes = <String>[];
    ApiService.setHttpClient(
      MockClient((r) async {
        if (r.method != 'GET') writes.add('${r.method} ${r.url.path}');
        if (r.method == 'PUT') expect(jsonDecode(r.body)['granted'], false);
        return http.Response(jsonEncode({'opinions': writes.isEmpty}), 200);
      }),
    );
    await t.pumpWidget(const MaterialApp(home: PrivacyScreen(admin: false)));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    Future<void> tap(String label) async {
      await t.ensureVisible(find.text(label));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.text(label));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    await tap('Retirer mon accord et effacer mes avis');
    await tap('Retirer et effacer');
    await tap('Supprimer mon compte');
    await tap('Annuler');
    expect(writes, ['PUT /me/consents/opinions']);
    await tap('Supprimer mon compte');
    await tap('Supprimer définitivement');
    expect(writes.last, 'DELETE /me');
    expect(await AuthService.isLoggedIn(), false);
  });
}
