import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/legal_snapshot.dart';
import 'auth_service.dart';
import 'api_transport.dart';
export 'api_transport.dart' show ApiResponse;

/// Endpoint definitions. Transport, decoding, retries and session expiry are shared.
class ApiService {
  static String get legalVersion => bundledLegal['version'] as String;
  static const pageSize = 50;
  static final _request = ApiTransport.request;
  @visibleForTesting
  static void setHttpClient(http.Client client) =>
      ApiTransport.setHttpClient(client);

  static Future<ApiResponse> register({
    required String username,
    required String email,
    required String password,
    required String termsVersion,
  }) async => _saveSession(
    await _request(
      'POST',
      '/register',
      public: true,
      body: {
        'username': username,
        'email': email,
        'password': password,
        'terms_version': termsVersion,
      },
    ),
  );

  static Future<ApiResponse> login({
    required String email,
    required String password,
  }) async => _saveSession(
    await _request(
      'POST',
      '/login',
      public: true,
      body: {'email': email, 'password': password},
    ),
  );

  static Future<ApiResponse> _saveSession(ApiResponse response) async {
    if (!response.success) return response;
    final token = response.data?['access_token'];
    if (token is! String || token.isEmpty) {
      return ApiResponse(
        success: false,
        message: 'La connexion n’a pas pu être confirmée.',
      );
    }
    try {
      await AuthService.saveToken(token);
      return response;
    } catch (_) {
      return ApiResponse(
        success: false,
        message:
            'Impossible de conserver votre connexion sur cet appareil. Réessayez.',
      );
    }
  }

  static Future<ApiResponse> getMe() => _request('GET', '/me');
  static Future<ApiResponse> getUserData() => _request('GET', '/me/data');
  static Future<ApiResponse> createUserData(Map<String, dynamic> data) =>
      _request('POST', '/me/data', body: data);
  static Future<ApiResponse> updateUserData(Map<String, dynamic> data) =>
      _request('PATCH', '/me/data', body: data);
  static Future<ApiResponse> updateAccount(Map<String, dynamic> data) =>
      _request('PATCH', '/me', body: data);
  static Future<ApiResponse> getProfessionalStatuses() =>
      _request('GET', '/user_data/professional');
  static Future<ApiResponse> getGenders() =>
      _request('GET', '/user_data/gender');
  static Future<ApiResponse> getConsents() => _request('GET', '/me/consents');
  static Future<ApiResponse> setConsent(
    String purpose,
    bool granted, {
    String? version,
  }) => _request(
    'PUT',
    '/me/consents/$purpose',
    body: {'granted': granted, 'version': version ?? legalVersion},
  );
  static Future<ApiResponse> getMatches() => _request('GET', '/me/stats/match');
  static Future<ApiResponse> exportData() => _request('GET', '/me/export');
  static Future<ApiResponse> deleteAccount() async {
    final response = await _request('DELETE', '/me');
    if (response.success) await AuthService.deleteToken();
    return response;
  }

  static Future<ApiResponse> getAssemblyVotes(
    String id, {
    bool compact = false,
  }) => _request(
    'GET',
    '/law/assembly_votes/${Uri.encodeComponent(id)}',
    query: compact ? {'compact': 'true'} : null,
    public: true,
    retry: true,
    timeout: const Duration(seconds: 7),
  );
  static Future<ApiResponse> getLegalCatalog() => _request(
    'GET',
    '/catalog/legal',
    public: true,
    timeout: const Duration(seconds: 4),
  );
  static Future<ApiResponse> getGameCatalog() => _request(
    'GET',
    '/catalog/games',
    public: true,
    timeout: const Duration(seconds: 4),
  );
  static Future<ApiResponse> requestLawRefresh() =>
      _request('POST', '/admin/law/resync-voted');
  static Future<ApiResponse> getPoliticalWatch() =>
      _request('GET', '/admin/political-watch');

  static Future<ApiResponse> getInstitutionCatalog() => _request(
    'GET',
    '/catalog/institutions',
    public: true,
    timeout: const Duration(seconds: 5),
  );
  static Future<ApiResponse> getPoliticalCatalog() => _request(
    'GET',
    '/catalog/parties',
    public: true,
    timeout: const Duration(seconds: 3),
  );
  static Future<ApiResponse> getAllLaws({
    String? group,
    String query = '',
    int offset = 0,
    int limit = 25,
  }) => _request(
    'GET',
    '/law',
    public: true,
    retry: true,
    timeout: const Duration(seconds: 6),
    query: {
      'group': ?group,
      'q': query,
      'offset': '$offset',
      'limit': '$limit',
    },
  );
  static Future<ApiResponse> getLaw(String id) =>
      _request('GET', '/law/${Uri.encodeComponent(id)}', public: true);
  static Future<ApiResponse> removeVote(String id) =>
      _request('DELETE', '/law/${Uri.encodeComponent(id)}/my-vote');
  static Future<ApiResponse> getMyLawVote(String id) =>
      _request('GET', '/law/${Uri.encodeComponent(id)}/my-vote');
  static Future<ApiResponse> saveLawVote(String id, String position) =>
      _request(
        'PUT',
        '/law/${Uri.encodeComponent(id)}/my-vote',
        body: {'position': position},
      );
  static Future<ApiResponse> getSavedLawState(String id) =>
      _request('GET', '/law/${Uri.encodeComponent(id)}/saved-state');
  static Future<ApiResponse> updateSavedLawState(
    String id, {
    bool? favorite,
    bool? archived,
  }) => _request(
    'PATCH',
    '/law/${Uri.encodeComponent(id)}/saved-state',
    body: {'favorite': ?favorite, 'archived': ?archived},
  );
  static Map<String, String> _page(int offset) => {
    'offset': '$offset',
    'limit': '$pageSize',
  };
  static Future<ApiResponse> getAllUsers({int offset = 0}) =>
      _request('GET', '/admin/users', query: _page(offset));
  static Future<ApiResponse> getMyVotes({
    int offset = 0,
    bool overview = false,
    DateTime? since,
    DateTime? until,
  }) => _request(
    'GET',
    '/me/votes',
    query: {
      ..._page(offset),
      if (overview) 'overview': 'true',
      if (since != null) 'since': since.toUtc().toIso8601String(),
      if (until != null) 'until': until.toUtc().toIso8601String(),
    },
  );
  static Future<ApiResponse> getSavedLaws({
    String collection = 'favorites',
    int offset = 0,
  }) => _request(
    'GET',
    '/me/saved-laws',
    query: {..._page(offset), 'collection': collection},
  );
}
