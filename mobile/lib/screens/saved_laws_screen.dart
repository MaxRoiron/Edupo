import 'package:flutter/material.dart';
import '../widgets/civic_alert.dart';

import '../models/law.dart';
import '../services/api_service.dart';
import 'sign_in_prompt.dart';
import '../theme/civic_theme.dart';
import '../widgets/civic_components.dart';
import 'law_detail_screen.dart';

class SavedLawsScreen extends StatefulWidget {
  const SavedLawsScreen({super.key});

  @override
  State<SavedLawsScreen> createState() => _SavedLawsScreenState();
}

class _SavedLawsScreenState extends State<SavedLawsScreen> {
  String _collection = 'favorites';
  List<Map<String, dynamic>> _laws = [];
  bool _loading = true;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  bool _hasMore = false;
  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    final response = await ApiService.getSavedLaws(
      collection: _collection,
      offset: more ? _laws.length : 0,
    );
    if (!mounted || request != _request) return;
    if (handlePrivateAccess(context, response)) return;
    setState(() {
      _loading = false;
      if (response.success) {
        final page = List<Map<String, dynamic>>.from(
          response.data?['list'] ?? [],
        );
        _hasMore = page.length == ApiService.pageSize;
        _laws = more ? [..._laws, ...page] : page;
      } else {
        _error =
            response.message ?? 'Impossible de charger vos lois enregistrées.';
      }
    });
  }

  void _select(String collection) {
    if (_collection == collection) return;
    setState(() => _collection = collection);
    _load();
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

  Future<void> _remove(Map<String, dynamic> item) async {
    final response = await ApiService.updateSavedLawState(
      item['law_id'].toString(),
      favorite: _collection == 'favorites' ? false : null,
      archived: _collection == 'archives' ? false : null,
    );
    if (!mounted) return;
    if (handlePrivateAccess(context, response)) return;
    if (response.success) {
      _load();
    } else {
      await CivicAlert.error(
        context,
        response.message ?? 'Modification impossible.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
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
                            'VOTRE BIBLIOTHÈQUE',
                            style: TextStyle(
                              color: Civic.blue,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 9),
                          Text(
                            'À garder sous la main.',
                            style: Civic.heading(31),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Vos favoris et vos archives restent privés et synchronisés avec votre compte.',
                            style: TextStyle(
                              color: Civic.muted,
                              fontSize: 14,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Favoris'),
                                avatar: const Icon(
                                  Icons.star_rounded,
                                  size: 18,
                                ),
                                selected: _collection == 'favorites',
                                onSelected: (_) => _select('favorites'),
                              ),
                              ChoiceChip(
                                label: const Text('Archives'),
                                avatar: const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 18,
                                ),
                                selected: _collection == 'archives',
                                onSelected: (_) => _select('archives'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.all(64),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          else if (_error != null)
                            CivicNotice(
                              message: _error!,
                              error: true,
                              action: 'Réessayer',
                              onAction: _load,
                            )
                          else if (_laws.isEmpty)
                            _empty()
                          else
                            ..._laws.map(_lawCard),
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

  Widget _empty() => Container(
    padding: const EdgeInsets.all(26),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: Civic.line),
      borderRadius: BorderRadius.circular(Civic.radius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          _collection == 'favorites'
              ? Icons.star_outline_rounded
              : Icons.inventory_2_outlined,
          color: Civic.blue,
          size: 32,
        ),
        const SizedBox(height: 14),
        Text(
          _collection == 'favorites'
              ? 'Aucun favori pour le moment.'
              : 'Aucune archive pour le moment.',
          style: Civic.heading(20),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ouvrez une fiche de loi pour la conserver ici.',
          style: TextStyle(color: Civic.muted, height: 1.5),
        ),
      ],
    ),
  );

  Widget _lawCard(Map<String, dynamic> item) => Container(
    margin: const EdgeInsets.only(bottom: 13),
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
          item['category']?.toString().toUpperCase() ?? 'LOI',
          style: const TextStyle(
            color: Civic.blue,
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          item['short_title']?.toString().isNotEmpty == true
              ? item['short_title'].toString()
              : item['title']?.toString() ?? 'Loi',
          style: Civic.heading(20),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            if (item['favorite'] == true) const Chip(label: Text('Favori')),
            if (item['archived'] == true) const Chip(label: Text('Archivé')),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (item['is_active'] == true)
              Expanded(
                child: TextButton.icon(
                  onPressed: () => _openLaw(item),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Lire la fiche'),
                ),
              )
            else
              const Expanded(
                child: Text(
                  'Fiche indisponible',
                  style: TextStyle(color: Civic.muted),
                ),
              ),
            IconButton(
              tooltip: _collection == 'favorites'
                  ? 'Retirer des favoris'
                  : 'Retirer des archives',
              onPressed: () => _remove(item),
              icon: const Icon(Icons.close_rounded),
            ),
          ],
        ),
      ],
    ),
  );
}
