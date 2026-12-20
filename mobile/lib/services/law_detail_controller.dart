import 'package:flutter/foundation.dart';
import 'api_service.dart';
import '../repositories/legal_repository.dart';
import 'auth_service.dart';

/// Account-scoped state. A late read cannot overwrite a new choice or a new session.
class LawDetailController extends ChangeNotifier {
  LawDetailController(this.lawId) {
    AuthService.sessionChanges.addListener(_reset);
    _readVote();
    _readSaved();
  }
  final String lawId;
  bool savingVote = false,
      savingSaved = false,
      favorite = false,
      archived = false;
  String? vote;
  int _voteRevision = 0, _savedRevision = 0;

  @override
  void dispose() {
    AuthService.sessionChanges.removeListener(_reset);
    _voteRevision++;
    _savedRevision++;
    super.dispose();
  }

  void _reset() {
    vote = null;
    favorite = archived = savingSaved = savingVote = false;
    _readVote();
    _readSaved();
    notifyListeners();
  }

  void _applySaved(ApiResponse response) {
    favorite = response.data?['favorite'] == true;
    archived = response.data?['archived'] == true;
  }

  Future<void> _readSaved() async {
    final rev = ++_savedRevision;
    final response = await ApiService.getSavedLawState(lawId);
    if (rev != _savedRevision || !response.success) return;
    _applySaved(response);
    notifyListeners();
  }

  Future<void> _readVote() async {
    final rev = ++_voteRevision;
    final response = await ApiService.getMyLawVote(lawId);
    if (rev != _voteRevision || !response.success) return;
    vote = switch (response.data?['position']) {
      'pour' => 'oui',
      'contre' => 'non',
      'abstention' => 'abstention',
      _ => null,
    };
    notifyListeners();
  }

  Future<ApiResponse?> toggleSaved({required bool isFavorite}) async {
    if (savingSaved) return null;
    final rev = ++_savedRevision;
    savingSaved = true;
    notifyListeners();
    final response = await ApiService.updateSavedLawState(
      lawId,
      favorite: isFavorite ? !favorite : null,
      archived: isFavorite ? null : !archived,
    );
    if (rev != _savedRevision) {
      return response.statusCode == 401 ? response : null;
    }
    if (response.success) _applySaved(response);
    savingSaved = false;
    notifyListeners();
    return response;
  }

  Future<ApiResponse?> submit(
    String value,
    Future<bool> Function(LegalEdition) askConsent,
  ) async {
    if (savingVote) return null;
    final rev = ++_voteRevision;
    savingVote = true;
    notifyListeners();
    try {
      final position = const {
        'oui': 'pour',
        'non': 'contre',
        'abstention': 'abstention',
      }[value]!;
      var response = await ApiService.getConsents();
      if (response.success && response.data?['opinions'] != true) {
        final edition = await LegalEdition.forVersion(
          response.data?['version'],
        );
        if (edition == null) {
          return ApiResponse(
            success: false,
            message: 'Le texte de consentement a changé. Réessayez.',
          );
        }
        if (rev != _voteRevision ||
            !await askConsent(edition) ||
            rev != _voteRevision) {
          return null;
        }
        response = await ApiService.setConsent(
          'opinions',
          true,
          version: edition.version,
        );
      }
      if (response.success && rev == _voteRevision) {
        response = await ApiService.saveLawVote(lawId, position);
      }
      if (rev != _voteRevision) {
        return response.statusCode == 401 ? response : null;
      }
      if (response.success) vote = value;
      return response;
    } finally {
      if (rev == _voteRevision) {
        savingVote = false;
        notifyListeners();
      }
    }
  }
}
