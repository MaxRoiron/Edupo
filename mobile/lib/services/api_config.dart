import 'package:flutter/foundation.dart'
    show kReleaseMode, kIsWeb, TargetPlatform, defaultTargetPlatform;

class ApiConfig {
  static bool validProductionUrl(String value) {
    final url = Uri.tryParse(value);
    return url != null &&
        url.scheme == 'https' &&
        url.host.isNotEmpty &&
        !['localhost', '127.0.0.1', '::1', '10.0.2.2'].contains(url.host) &&
        !url.hasQuery &&
        !url.hasFragment &&
        url.userInfo.isEmpty;
  }

  /// Base URL du backend.
  /// - Web (Chrome) : localhost directement
  /// - Émulateur Android : 10.0.2.2 pointe vers localhost de la machine hôte
  /// - iOS Simulator / Linux Desktop : localhost
  /// - Appareil physique : remplacer par l'IP locale (ex: 192.168.x.x)
  static String get baseUrl {
    const configured = String.fromEnvironment('API_BASE_URL');
    if (kReleaseMode && !validProductionUrl(configured)) {
      throw StateError(
        'API_BASE_URL HTTPS doit être définie pour la publication.',
      );
    }
    if (configured.isNotEmpty) {
      return configured.replaceFirst(RegExp(r'/+$'), '');
    }
    if (kIsWeb) {
      return 'http://127.0.0.1:8000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }
}
