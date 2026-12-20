import 'package:flutter/material.dart';
import '../widgets/civic_alert.dart';

import '../models/law.dart';
import '../services/api_service.dart';
import 'sign_in_prompt.dart';
import '../theme/civic_theme.dart';
import '../widgets/civic_components.dart';
import 'law_detail_screen.dart';
import 'privacy_screen.dart';

class MyVotesScreen extends StatefulWidget {
  const MyVotesScreen({super.key});

  @override
  State<MyVotesScreen> createState() => _MyVotesScreenState();
}

class _MyVotesScreenState extends State<MyVotesScreen> {
  List<Map<String, dynamic>> _votes = [];
  bool _loading = true;
  bool _thisWeek = false;
  String? _error;

  List<Map<String, dynamic>> get _visibleVotes {
    if (!_thisWeek || _total != null) return _votes;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final end = DateTime(start.year, start.month, start.day + 7);
    return _votes.where((vote) {
      final timestamp = DateTime.tryParse(vote['voted_at']?.toString() ?? '');
      if (timestamp == null) return false;
      final local = timestamp.toLocal();
      return !local.isBefore(start) && local.isBefore(end);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _hasMore = false, _hasUndated = false;
  int? _total, _results;
  int _revision = 0;
  DateTime? _since, _until;
  void _selectPeriod(bool weekly) {
    if (_thisWeek == weekly) return;
    _thisWeek = weekly;
    // Never show the previous period's figures under a new label.
    _votes = [];
    _total = _results = null;
    _hasMore = _hasUndated = false;
    _load();
  }

  Future<void> _load({bool more = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final revision = ++_revision;
    if (!more) {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day - now.weekday + 1);
      _since = _thisWeek ? start : null;
      _until = _thisWeek
          ? DateTime(start.year, start.month, start.day + 7)
          : null;
    }
    final response = await ApiService.getMyVotes(
      overview: true,
      since: _since,
      until: _until,
      offset: more ? _votes.length : 0,
    );
    if (!mounted || revision != _revision) return;
    if (handlePrivateAccess(context, response)) return;
    setState(() {
      _loading = false;
      if (response.success) {
        final page = List<Map<String, dynamic>>.from(
          response.data?['items'] ?? response.data?['list'] ?? [],
        );
        _votes = more ? [..._votes, ...page] : page;
        _total = response.data?['total'];
        _results = response.data?['with_results'];
        _hasUndated = response.data?['has_undated'] == true;
        _hasMore = _total == null
            ? page.length == ApiService.pageSize
            : _votes.length < _total!;
      } else {
        _error =
            response.message ?? 'Vos votes sont momentanément indisponibles.';
      }
    });
  }

  Future<void> _remove(Map<String, dynamic> item) async {
    final agreed = await confirmChoice(
      context,
      'Retirer mon avis ?',
      item['title']?.toString() ?? 'Loi',
      'Retirer mon avis',
      destructive: true,
    );
    if (!mounted || !agreed) return;
    final result = await ApiService.removeVote(item['law_id'].toString());
    if (!mounted) return;
    if (handlePrivateAccess(context, result)) return;
    if (result.success) {
      await _load();
    } else {
      await CivicAlert.error(
        context,
        result.message ?? 'Suppression impossible.',
      );
    }
  }

  Future<void> _openLaw(Map<String, dynamic> item) async {
    final response = await ApiService.getLaw(item['law_id'].toString());
    if (!mounted) return;
    if (!response.success || response.data == null) {
      await CivicAlert.error(context, 'Cette fiche n’est pas disponible.');
      return;
    }
    await Navigator.of(context).push(
      CivicPageRoute(
        context: context,
        builder: (_) => LawDetailScreen(law: Law.fromJson(response.data!)),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleVotes;
    final results = visible.where((vote) => vote['assembly'] != null).length;
    return Theme(
      data: Civic.theme(context),
      child: Scaffold(
        backgroundColor: Civic.paper,
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 660),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 10, 22, 36),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Retour au compte',
                                  onPressed: () => Navigator.maybePop(context),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                ),
                                const Spacer(),
                                const CivicWordmark(size: 24),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'VOTRE PARTICIPATION',
                              style: TextStyle(
                                color: Civic.blue,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 9),
                            Text('Mes votes.', style: Civic.heading(36)),
                            const SizedBox(height: 12),
                            const Text(
                              'Retrouvez vos avis et, lorsqu’il existe, le résultat du scrutin à l’Assemblée nationale.',
                              style: TextStyle(
                                color: Civic.muted,
                                fontSize: 14,
                                height: 1.6,
                              ),
                            ),
                            const SizedBox(height: 25),
                            if (!_loading &&
                                _error == null &&
                                (_votes.isNotEmpty || _thisWeek)) ...[
                              Wrap(
                                spacing: 8,
                                children: [
                                  ChoiceChip(
                                    label: const Text('Tous mes votes'),
                                    selected: !_thisWeek,
                                    onSelected: (_) => _selectPeriod(false),
                                  ),
                                  ChoiceChip(
                                    label: const Text('Cette semaine'),
                                    selected: _thisWeek,
                                    onSelected: (_) => _selectPeriod(true),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              _summary(
                                _total ?? visible.length,
                                _results ?? results,
                              ),
                              if (_hasMore && _total == null)
                                const Text(
                                  'Bilan des avis chargés. Affichez la suite pour compléter le total.',
                                ),
                            ],
                            if (_loading)
                              const Padding(
                                padding: EdgeInsets.all(64),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (_error != null)
                              CivicNotice(
                                message: _error!,
                                error: true,
                                action: 'Réessayer',
                                onAction: _load,
                              )
                            else if (visible.isEmpty)
                              _empty(
                                weekly: _thisWeek,
                                hasHistorical:
                                    _hasUndated ||
                                    _votes.any(
                                      (vote) => vote['voted_at'] == null,
                                    ),
                              )
                            else
                              ...visible.map(_voteCard),
                            if (_hasMore && !_loading && _error == null)
                              TextButton(
                                onPressed: () => _load(more: true),
                                child: const Text('Afficher la suite'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summary(int votes, int results) => Container(
    margin: const EdgeInsets.only(bottom: 22),
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Civic.blue,
      borderRadius: BorderRadius.circular(Civic.radius),
    ),
    child: Row(
      children: [
        Expanded(child: _summaryValue('$votes', 'avis enregistrés')),
        Container(width: 1, height: 42, color: Colors.white30),
        const SizedBox(width: 20),
        Expanded(child: _summaryValue('$results', 'résultats officiels')),
      ],
    ),
  );

  Widget _summaryValue(String value, String label) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: Civic.heading(29, color: Colors.white)),
      const SizedBox(height: 3),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
    ],
  );

  Widget _empty({bool weekly = false, bool hasHistorical = false}) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Civic.line),
      borderRadius: BorderRadius.circular(Civic.radius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.how_to_vote_outlined, color: Civic.blue, size: 32),
        const SizedBox(height: 16),
        Text(
          weekly ? 'Aucun vote cette semaine.' : 'À vous de jouer.',
          style: Civic.heading(23),
        ),
        const SizedBox(height: 9),
        Text(
          weekly
              ? hasHistorical
                    ? 'Les anciens votes sans date restent dans « Tous mes votes ». Ils ne peuvent pas être attribués à cette semaine.'
                    : 'Vos avis enregistrés cette semaine apparaîtront ici.'
              : 'Vous n’avez pas encore donné votre avis sur une loi. Explorez les textes depuis l’accueil.',
          style: const TextStyle(color: Civic.muted, height: 1.5),
        ),
      ],
    ),
  );

  Widget _voteCard(Map<String, dynamic> item) {
    final assembly = item['assembly'] as Map<String, dynamic>?;
    final position = item['position']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Civic.line),
        borderRadius: BorderRadius.circular(Civic.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (item['category']?.toString().isNotEmpty ?? false)
                ? item['category'].toString().toUpperCase()
                : 'LOI',
            style: const TextStyle(
              color: Civic.blue,
              fontSize: 10,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            item['short_title']?.toString().isNotEmpty == true
                ? item['short_title'].toString()
                : item['title']?.toString() ?? 'Loi',
            style: Civic.heading(20),
          ),
          const SizedBox(height: 17),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                color: Civic.blue,
                size: 18,
              ),
              const SizedBox(width: 7),
              Expanded(child: Text('Votre avis : ${_positionLabel(position)}')),
            ],
          ),
          const SizedBox(height: 12),
          if (assembly == null)
            const Text(
              'Résultat parlementaire non publié pour ce texte.',
              style: TextStyle(color: Civic.muted, fontSize: 13),
            )
          else ...[
            const Text(
              'ASSEMBLÉE NATIONALE',
              style: TextStyle(
                color: Civic.muted,
                fontWeight: FontWeight.w800,
                fontSize: 10,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 6),
            if (assembly['sort']?.toString().trim().isNotEmpty == true)
              Text(
                'Résultat : ${assembly['sort']}',
                style: const TextStyle(
                  color: Civic.blue,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            Text(
              '${assembly['pour'] ?? 0} pour  ·  ${assembly['contre'] ?? 0} contre  ·  ${assembly['abstentions'] ?? 0} abstentions',
              style: const TextStyle(fontWeight: FontWeight.w700, height: 1.5),
            ),
          ],
          if (item['is_active'] == true) ...[
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: () => _openLaw(item),
              icon: const Icon(Icons.arrow_forward_rounded, size: 17),
              label: const Text('Relire la fiche'),
            ),
          ],
          TextButton.icon(
            onPressed: () => _remove(item),
            icon: const Icon(Icons.delete_outline, size: 17),
            label: const Text('Retirer mon avis'),
          ),
        ],
      ),
    );
  }

  String _positionLabel(String position) => switch (position) {
    'pour' => 'Pour',
    'contre' => 'Contre',
    'abstention' => 'Abstention',
    _ => 'Non renseigné',
  };
}
