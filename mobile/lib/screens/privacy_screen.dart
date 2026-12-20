import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../widgets/civic_alert.dart';
import '../widgets/civic_components.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/api_service.dart';
import 'sign_in_prompt.dart';
import '../services/auth_service.dart';

import '../repositories/legal_repository.dart';

Future<bool> confirmChoice(
  BuildContext context,
  String title,
  String explanation,
  String action, {
  bool destructive = false,
}) => CivicAlert.show(
  context,
  title: title,
  message: explanation,
  action: action,
  icon: Icons.privacy_tip_outlined,
  destructive: destructive,
);

Future<bool> consentToOpinions(BuildContext context, [LegalEdition? edition]) =>
    confirmChoice(
      context,
      'Enregistrer mes avis',
      (edition ?? LegalEdition.bundled).opinions,
      'J’accepte le traitement de mes avis',
    );

class LegalLink extends StatelessWidget {
  const LegalLink({super.key, this.edition});
  final LegalEdition? edition;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => LegalScreen(edition: edition)),
    ),
    child: const Text(
      'CGU, confidentialité et crédits',
      textAlign: TextAlign.center,
    ),
  );
}

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key, this.edition});
  final LegalEdition? edition;
  @override
  Widget build(BuildContext context) => FutureBuilder<LegalEdition?>(
    future: edition == null ? LegalEdition.fetch() : null,
    initialData: edition ?? LegalEdition.bundled,
    builder: (context, snapshot) =>
        _LegalContent(snapshot.data ?? LegalEdition.bundled),
  );
}

class _LegalContent extends StatelessWidget {
  const _LegalContent(this.edition);
  final LegalEdition edition;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Informations légales')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Text(edition.notice),
          Text('Version ${edition.version}'),
          for (final entry in edition.sections.entries) ...[
            const SizedBox(height: 24),
            Text(entry.key, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SelectableText(entry.value),
          ],
        ],
      ),
    ),
  );
}

class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key, required this.admin});
  final bool admin;
  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  Map<String, dynamic>? _state;
  LegalEdition _legal = LegalEdition.bundled;
  String? _error;
  bool _busy = false;
  List<dynamic>? _results;
  @override
  void initState() {
    super.initState();
    AuthService.sessionChanges.addListener(_leave);
    _load();
  }

  void _leave() {
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  void dispose() {
    AuthService.sessionChanges.removeListener(_leave);
    super.dispose();
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await operation();
    } catch (_) {
      if (mounted) _error = 'Impossible de terminer cette action. Réessayez.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _load() => _run(() async {
    final result = await ApiService.getConsents();
    if (!mounted) return;
    if (handlePrivateAccess(context, result)) return;
    _state = result.success ? result.data : null;
    _error = result.message;
    if (_state != null) {
      final edition = await LegalEdition.forVersion(_state?['version']);
      if (edition != null) _legal = edition;
    }
  });
  Future<void> _change(String purpose, bool enable) => _run(() async {
    if (!mounted) return;
    final opinions = purpose == 'opinions';
    if (enable &&
        _state?['version'] != null &&
        _state?['version'] != _legal.version) {
      _error = 'Texte actualisé indisponible. Réessayez.';
      return;
    }
    final ok = await confirmChoice(
      context,
      enable
          ? 'Activer la proximité'
          : (opinions
                ? 'Effacer tous mes avis ?'
                : 'Désactiver la proximité ?'),
      enable
          ? _legal.matching
          : (opinions
                ? 'Cette action irréversible retire votre accord et supprime tous vos avis. Le calcul de proximité sera aussi désactivé. Vos favoris et archives sont conservés.'
                : 'Vos avis seront conservés et le calcul sera désactivé.'),
      enable
          ? 'J’accepte ce calcul'
          : (opinions ? 'Retirer et effacer' : 'Désactiver'),
      destructive: opinions,
    );
    if (!mounted || !ok) return;
    final r = await ApiService.setConsent(
      purpose,
      enable,
      version: _legal.version,
    );
    if (!mounted || handlePrivateAccess(context, r)) return;
    if (r.success) {
      _state = r.data;
      _results = null;
    } else {
      _error = r.message;
    }
  });
  Future<void> _export() => _run(() async {
    final ok = await confirmChoice(
      context,
      'Exporter mes données',
      'Le fichier JSON contient vos informations personnelles et vos éventuels avis politiques. Enregistrez-le dans un endroit sûr.',
      'Choisir la destination',
    );
    if (!mounted || !ok) return;
    final result = await ApiService.exportData();
    if (!mounted) return;
    if (handlePrivateAccess(context, result)) return;
    if (!result.success) {
      _error = result.message;
      return;
    }
    final dir = await (await getTemporaryDirectory()).createTemp('edupo-');
    try {
      final file = File('${dir.path}/edupo.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(result.data),
      );
      if (!mounted) return;
      final box = context.findRenderObject()! as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } finally {
      await dir.delete(recursive: true);
    }
  });
  Future<void> _delete() => _run(() async {
    final ok = await confirmChoice(
      context,
      'Supprimer mon compte ?',
      'Votre compte, votre profil, vos avis, favoris, archives et choix de confidentialité seront définitivement supprimés.',
      'Supprimer définitivement',
      destructive: true,
    );
    if (!mounted || !ok) return;
    final result = await ApiService.deleteAccount();
    if (!mounted || handlePrivateAccess(context, result)) return;
    if (!result.success) _error = result.message;
  });
  @override
  Widget build(BuildContext context) {
    final choices = _state;
    return Scaffold(
      appBar: AppBar(title: const Text('Mes données')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_error != null)
              CivicNotice(
                message: _error!,
                error: true,
                action: 'Réessayer',
                onAction: _busy ? null : _load,
              ),
            Text('Mes avis', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Text(_legal.opinions),
            if (choices != null) ...[
              if (choices['opinions'] == true || choices['has_votes'] == true)
                OutlinedButton(
                  onPressed: _busy ? null : () => _change('opinions', false),
                  child: const Text('Retirer mon accord et effacer mes avis'),
                )
              else
                const Text('Votre accord vous sera demandé au premier vote.'),
              if (choices['matching_available'] == true ||
                  choices['matching'] == true) ...[
                const Divider(height: 36),
                Text(_legal.matching),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Proximité avec les partis'),
                  value: choices['matching'] == true,
                  onChanged: _busy || choices['opinions'] != true
                      ? null
                      : (v) => _change('matching', v),
                ),
                if (choices['matching'] == true &&
                    choices['matching_available'] == true) ...[
                  Text(
                    'Minimum de ${choices["minimum_votes"]} avis communs par parti.',
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() async {
                            final r = await ApiService.getMatches();
                            if (!context.mounted ||
                                handlePrivateAccess(context, r)) {
                              return;
                            }
                            _results = r.data?['list'] as List?;
                            _error = r.message;
                          }),
                    child: const Text('Voir mes résultats'),
                  ),
                  if (_results?.isEmpty == true)
                    const Text('Pas encore assez de votes communs.'),
                  for (final item in _results ?? [])
                    ListTile(
                      title: Text(item['party_name']),
                      subtitle: Text(
                        '${item["common_votes_count"]} votes communs',
                      ),
                      trailing: Text('${item["match_percentage"]} %'),
                    ),
                ],
              ],
            ],
            const Divider(height: 36),
            OutlinedButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Exporter mes données'),
            ),
            if (!widget.admin)
              TextButton(
                onPressed: _busy ? null : _delete,
                child: Text(
                  'Supprimer mon compte',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const LegalLink(),
          ],
        ),
      ),
    );
  }
}
