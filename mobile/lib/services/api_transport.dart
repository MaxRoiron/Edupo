import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'auth_service.dart';
import 'http_client.dart';

class ApiResponse {
  final bool success;
  final String? message;
  final Map<String, dynamic>? data;
  final int? statusCode;
  final bool partialFeed;
  ApiResponse({
    required this.success,
    this.message,
    this.data,
    this.statusCode,
    this.partialFeed = false,
  });
}

class ApiTransport {
  static http.Client _client = createHttpClient();

  static void setHttpClient(http.Client client) => _client = client;

  static Future<ApiResponse> request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool public = false,
    bool retry = false,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      final token = public ? null : await AuthService.getToken();
      if (!public && (token == null || token.isEmpty)) {
        return ApiResponse(
          success: false,
          statusCode: 401,
          message: 'Connectez-vous pour continuer.',
        );
      }
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}$path',
      ).replace(queryParameters: query);
      final headers = {
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json; charset=utf-8',
        if (token != null) 'Authorization': 'Bearer $token',
      };
      Future<http.Response> send() => switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'DELETE' => _client.delete(uri, headers: headers),
        'PUT' => _client.put(uri, headers: headers, body: jsonEncode(body)),
        'PATCH' => _client.patch(uri, headers: headers, body: jsonEncode(body)),
        'POST' => _client.post(uri, headers: headers, body: jsonEncode(body)),
        _ => throw ArgumentError(method),
      };
      final attempts = retry && method == 'GET' ? 3 : 1;
      late http.Response response;
      for (var i = 0; i < attempts; i++) {
        try {
          response = await send().timeout(timeout);
          if (i + 1 == attempts ||
              ![502, 503, 504].contains(response.statusCode) ||
              response.headers.containsKey('retry-after')) {
            break;
          }
        } on http.ClientException {
          if (i + 1 == attempts) rethrow;
        } on TimeoutException {
          if (i + 1 == attempts) rethrow;
        }
        await Future<void>.delayed(Duration(milliseconds: 250 << i));
      }
      final code = response.statusCode;
      if (code == 401 &&
          token != null &&
          await AuthService.getToken() == token) {
        await AuthService.deleteToken();
      }
      dynamic decoded;
      try {
        if (response.bodyBytes.isNotEmpty) decoded = jsonDecode(response.body);
      } on FormatException {
        if (code >= 200 && code < 300) rethrow;
      }
      if (code >= 200 && code < 300) {
        return ApiResponse(
          success: true,
          statusCode: code,
          partialFeed: response.headers['x-edupo-feed'] == 'partial',
          data: decoded is List
              ? {'list': decoded}
              : Map<String, dynamic>.from(decoded ?? {}),
        );
      }
      final detail = decoded is Map ? decoded['detail'] : null;
      final message = switch (code) {
        401 =>
          public
              ? 'Adresse e-mail ou mot de passe incorrect.'
              : 'Connectez-vous à nouveau. Votre session a expiré.',
        403 => 'Cette action n’est pas autorisée pour ce compte.',
        404 => 'Cette information est indisponible.',
        409 when path.endsWith('/my-vote') =>
          'Le vote citoyen est fermé pour ce texte.',
        409 when path.startsWith('/me/consents') =>
          'Les conditions ont changé. Relisez-les avant de réessayer.',
        409 =>
          path == '/register' || path == '/me'
              ? 'Cette adresse e-mail est déjà utilisée.'
              : 'Ces informations existent déjà. Actualisez votre profil avant de réessayer.',
        422 =>
          'Vérifiez les informations saisies et la version de l’application.',
        429 => 'Trop de tentatives. Patientez avant de réessayer.',
        _ => 'Impossible de terminer cette action. Réessayez.',
      };
      return ApiResponse(
        success: false,
        statusCode: code,
        message: message,
        data: {'detail': detail},
      );
    } catch (_) {
      return ApiResponse(
        success: false,
        message: 'Connexion au serveur impossible. Réessayez.',
      );
    }
  }
}
