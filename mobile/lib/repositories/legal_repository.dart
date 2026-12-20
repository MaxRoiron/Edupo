import '../models/legal_snapshot.dart';
import '../services/api_service.dart';

class LegalEdition {
  LegalEdition._(this.version, this.notice, this.sections);
  final String version, notice;
  final Map<String, String> sections;

  String get opinions => sections['Opinions politiques']!;
  String get matching => sections['Proximité avec les partis']!;
  static final bundled = parse(bundledLegal)!;

  static LegalEdition? parse(Map<String, dynamic>? raw) {
    if (raw == null || raw['schemaVersion'] != 1) return null;
    final version = raw['version'];
    final notice = raw['notice'];
    final content = raw['sections'];
    if (version is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(version) ||
        DateTime.tryParse(version) == null ||
        notice is! String ||
        notice.trim().isEmpty ||
        content is! Map ||
        !content.keys.toSet().containsAll(const [
          'Conditions générales d’utilisation',
          'Opinions politiques',
          'Proximité avec les partis',
        ]) ||
        content.keys.any((k) => k is! String) ||
        content.values.any((s) => s is! String || s.trim().isEmpty)) {
      return null;
    }
    return LegalEdition._(
      version,
      notice,
      Map<String, String>.unmodifiable(content),
    );
  }

  static Future<LegalEdition?> fetch() async {
    final result = await ApiService.getLegalCatalog();
    return result.success ? parse(result.data) : null;
  }

  static Future<LegalEdition?> forVersion(Object? version) async {
    if (version == null || version == bundled.version) return bundled;
    final latest = await fetch();
    return latest?.version == version ? latest : null;
  }
}
