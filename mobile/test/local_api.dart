// Run with flutter test on an isolated local API containing one pending law.
// Only synthetic accounts created by this test are eligible for removal.
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/services/api_service.dart';
import 'package:mobile/services/auth_service.dart';
import 'package:mobile/services/api_config.dart';
import 'package:mobile/models/political_party.dart';

void main() {
  test('Flutter → API locale → PostgreSQL', () async {
    const url = String.fromEnvironment('API_BASE_URL');
    expect(url, isNotEmpty);
    expect(Uri.parse(url).host, '127.0.0.1');
    expect(ApiConfig.baseUrl, url);
    FlutterSecureStorage.setMockInitialValues({});
    final nonce = Random.secure().nextInt(1 << 31);
    final email = 'recette-$nonce@example.invalid';
    final password = 'Essai-unique-$nonce';
    final terms = await ApiService.getLegalCatalog();
    expect(terms.success, true);
    final catalog = await ApiService.getPoliticalCatalog();
    expect(PoliticalCatalog.fromJson(catalog.data!).parties, isNotEmpty);
    final laws = await ApiService.getAllLaws(group: 'pending');
    final id = laws.data!['list'].first['id'].toString();
    expect(
      (await ApiService.register(
        username: 'Recette',
        email: email,
        password: password,
        termsVersion: terms.data!['version'],
      )).statusCode,
      201,
    );
    try {
      expect((await ApiService.getMe()).data!['email'], email);
      expect((await ApiService.getConsents()).data!['terms'], true);
      expect(
        (await ApiService.createUserData({
          'age': 28,
          'phone_number': '0000',
          'gender_identity_id': 1,
          'professional_status_id': 1,
        })).success,
        true,
      );
      final cleared = await ApiService.updateUserData({
        'age': null,
        'phone_number': null,
        'gender_identity_id': null,
        'professional_status_id': null,
      });
      for (final field in [
        'age',
        'phone_number',
        'gender_identity_id',
        'professional_status_id',
      ]) {
        expect(cleared.data, containsPair(field, null));
      }
      expect((await ApiService.saveLawVote(id, 'pour')).statusCode, 403);
      expect((await ApiService.setConsent('opinions', true)).success, true);
      expect((await ApiService.saveLawVote(id, 'pour')).success, true);
      final overview = await ApiService.getMyVotes(
        overview: true,
        since: DateTime.now().subtract(const Duration(days: 1)),
        until: DateTime.now().add(const Duration(days: 1)),
      );
      expect(overview.data!['total'], 1);
      expect(overview.data!['items'], hasLength(1));
      expect((await ApiService.getMyLawVote(id)).data!['position'], 'pour');
      expect((await ApiService.getMatches()).statusCode, 403);
      expect((await ApiService.removeVote(id)).statusCode, 204);
      expect((await ApiService.getMyVotes()).data!['list'], isEmpty);
      expect((await ApiService.saveLawVote(id, 'contre')).success, true);
      expect(
        (await ApiService.updateSavedLawState(
          id,
          favorite: true,
          archived: true,
        )).success,
        true,
      );
      expect(
        (await ApiService.getSavedLaws(collection: 'archives')).data!['list'],
        hasLength(1),
      );
      final export = await ApiService.exportData();
      expect(export.data!['votes'], hasLength(1));
      expect(export.data!['consents'], hasLength(2));
      expect((await ApiService.setConsent('opinions', false)).success, true);
      expect((await ApiService.getMyVotes()).data!['list'], isEmpty);
      expect((await ApiService.getSavedLaws()).data!['list'], hasLength(1));
    } finally {
      if ((await ApiService.getMe()).data?['email'] == email) {
        expect((await ApiService.deleteAccount()).success, true);
      }
    }
    expect(await AuthService.isLoggedIn(), false);
    expect(
      (await ApiService.login(email: email, password: password)).statusCode,
      401,
    );
  });
}
