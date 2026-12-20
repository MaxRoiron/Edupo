import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../theme/civic_theme.dart';
import '../widgets/political_components.dart';
import 'sign_in_prompt.dart';
import '../widgets/civic_alert.dart';

class PoliticalWatchScreen extends StatefulWidget {
  const PoliticalWatchScreen({super.key});

  @override
  State<PoliticalWatchScreen> createState() => _PoliticalWatchScreenState();
}

class _PoliticalWatchScreenState extends State<PoliticalWatchScreen> {
  static const _feedNames = {
    'sync': 'Import complet',
    'dossiers': 'Dossiers',
    'scrutins': 'Scrutins',
    'agenda': 'Agenda',
    'organes': 'Groupes parlementaires',
    'rss': 'Vie publique',
  };
  static const _statuses = {
    'queued': 'En attente',
    'running': 'En cours',
    'ok': 'Terminée',
    'partial': 'Import partiel',
    'failed': 'Échec',
  };
  static const filters = {
    '': 'Tout',
    'candidatures': 'Candidatures',
    'retraits': 'Retraits',
    'alliances': 'Alliances',
    'programmes': 'Programmes',
  };
  String _filter = '';
  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _review;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final response = await ApiService.getPoliticalWatch();
    if (!mounted || handlePrivateAccess(context, response)) return;
    setState(() {
      _loading = false;
      if (response.success &&
          response.data?['items'] is List &&
          response.data?['sources'] is Map) {
        _review = response.data;
      } else {
        _review = null;
        _error = response.message ?? 'Veille indisponible.';
      }
    });
  }

  Future<void> _requestRefresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    final response = await ApiService.requestLawRefresh();
    if (!mounted || handlePrivateAccess(context, response)) return;
    setState(() => _loading = false);
    if (!response.success) {
      return CivicAlert.error(
        context,
        response.message ?? 'Relance impossible.',
      );
    }
    await _load();
  }

  String _date(String? iso) {
    final date = DateTime.tryParse(iso ?? '')?.toLocal();
    if (date == null) return 'En attente';
    final local = MaterialLocalizations.of(context);
    return '${local.formatShortDate(date)} à ${local.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  @override
  Widget build(BuildContext context) {
    final laws = _review?['laws'];
    final sources = (_review?['sources'] as Map? ?? {}).entries;
    final items = (_review?['items'] as List? ?? [])
        .where(
          (item) =>
              _filter.isEmpty || (item['categories'] as List).contains(_filter),
        )
        .toList();
    return PoliticalPage(
      title: 'Veille politique',
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
          itemCount: items.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PoliticalPanel(
                    blue: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Revue de presse', style: Civic.heading(22)),
                        const SizedBox(height: 8),
                        const Text(
                          'Ces articles sont à vérifier avant publication. La sélection automatique peut inclure des hypothèses ou des démentis.',
                        ),
                        const SizedBox(height: 12),
                        if (_loading) const LinearProgressIndicator(),
                        if (_error != null) Text(_error!),
                        for (final source in sources)
                          Text(
                            '${source.key} · ${source.value["error"] == null ? _date(source.value["success_at"]) : "Source indisponible"}',
                          ),
                        TextButton.icon(
                          onPressed: _loading ? null : _load,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Actualiser la liste'),
                        ),
                      ],
                    ),
                  ),
                  if (laws is Map)
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Collectes et publications'),
                      subtitle: Text(
                        'Dernier import complet · ${_date(laws["feeds"]?["sync"]?["success_at"])}',
                      ),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final feed in (laws['feeds'] as Map).entries)
                          Text(
                            '${_feedNames[feed.key] ?? feed.key} · ${_date(feed.value["success_at"])}'
                            '${feed.value["error"] == true
                                ? " · Échec du dernier essai"
                                : feed.value["stale"] == true
                                ? " · À actualiser"
                                : ""}',
                          ),
                        const SizedBox(height: 10),
                        for (final entry
                            in (_review?['editions'] as Map? ?? {}).entries)
                          Text(
                            '${entry.key} · ${entry.value ?? "Indisponible"}',
                          ),
                        if (laws['request'] != null)
                          Text(
                            'Relance · ${_statuses[laws["request"]["status"]] ?? "En attente"} · ${_date(laws["request"]["requested_at"])}',
                          ),
                        if (laws['can_request'] == true)
                          TextButton.icon(
                            onPressed:
                                _loading ||
                                    const {
                                      'queued',
                                      'running',
                                    }.contains(laws['request']?['status'])
                                ? null
                                : _requestRefresh,
                            icon: const Icon(Icons.sync),
                            label: const Text('Relancer la collecte des lois'),
                          ),
                      ],
                    ),
                  if (_review != null) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final entry in filters.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: _filter == entry.key,
                            onSelected: (_) =>
                                setState(() => _filter = entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _review!['updated_at'] == null
                          ? 'Première collecte en attente'
                          : '${items.length} article${items.length == 1 ? "" : "s"} à vérifier',
                      style: Civic.heading(18),
                    ),
                  ],
                ],
              );
            }
            final item = items[index - 1];
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: Civic.line),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  title: Text(item['title'], style: Civic.heading(16)),
                  subtitle: Text(
                    '${item["source"]} · ${_date(item["published_at"])}\n${(item["categories"] as List).map((tag) => filters[tag]).join(" · ")}',
                    style: const TextStyle(color: Civic.blue),
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => openPoliticalSource(context, item['url']),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
