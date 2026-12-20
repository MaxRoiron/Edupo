import 'dart:convert';
import 'dart:async';
import '../services/api_service.dart';
import '../services/public_cache.dart';
import 'package:flutter/services.dart';
import '../models/political_party.dart';

/// Display a valid local edition first, then revalidate without clearing the screen.
class PoliticalRepository {
  PoliticalRepository({Future<String> Function()? loadAsset})
    : _remote = loadAsset == null,
      _loadAsset =
          loadAsset ??
          (() =>
              rootBundle.loadString('assets/data/political_parties_2027.json'));
  static final instance = PoliticalRepository();
  final bool _remote;
  final Future<String> Function() _loadAsset;
  Future<PoliticalCatalog>? _cached;
  Future<PoliticalCatalog>? _refreshing;
  Map<String, dynamic>? _current;

  Future<PoliticalCatalog> load() => _cached ??= _local();

  Future<PoliticalCatalog> _local() async {
    try {
      if (!_remote) {
        return PoliticalCatalog.fromJson(jsonDecode(await _loadAsset()));
      }
      final disk = await PublicCache.parties.read().timeout(
        const Duration(milliseconds: 500),
        onTimeout: () => null,
      );
      Map<String, dynamic>? bundled;
      try {
        bundled = jsonDecode(await _loadAsset()) as Map<String, dynamic>;
      } catch (_) {
        // An existing disk snapshot remains usable.
      }
      final selected = newestEdition([
        if (disk is Map<String, dynamic>) disk,
        ?bundled,
      ]);
      _current = selected.raw;
      return selected.catalog;
    } catch (_) {
      _cached = null;
      rethrow;
    }
  }

  Future<PoliticalCatalog> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<PoliticalCatalog> _refresh() async {
    if (!_remote) return load();
    final request = ApiService.getPoliticalCatalog();
    PoliticalCatalog? local;
    try {
      local = await load();
    } catch (_) {
      /* Allow the API to repair a damaged snapshot. */
    }
    final response = await request;
    if (!response.success && local != null) return local;
    final best = newestEdition([?_current, ?response.data]);
    if (identical(best.raw, _current) && local != null) return local;
    _current = best.raw;
    _cached = Future.value(best.catalog);
    unawaited(PublicCache.parties.write(best.raw));
    return best.catalog;
  }

  // A stale server or offline copy must not undo a newer bundled edition.
  // For equal dates and revisions, prefer the first valid copy and avoid a redundant cache write.
  static ({PoliticalCatalog catalog, Map<String, dynamic> raw}) newestEdition(
    List<Map<String, dynamic>> editions,
  ) {
    final candidates = editions
        .where(
          (entry) =>
              entry['checkedAt'] is String &&
              DateTime.tryParse(entry['checkedAt']) != null &&
              (entry['revision'] ?? 1) is int,
        )
        .toList();
    int compare(Map<String, dynamic> a, Map<String, dynamic> b) {
      final byDay = (a['checkedAt'] as String).compareTo(b['checkedAt']);
      return byDay != 0
          ? byDay
          : ((a['revision'] ?? 1) as int).compareTo(b['revision'] ?? 1);
    }

    while (candidates.isNotEmpty) {
      final raw = candidates.reduce((a, b) => compare(a, b) >= 0 ? a : b);
      candidates.remove(raw);
      try {
        final catalog = PoliticalCatalog.fromJson(raw);
        if (catalog.parties.isEmpty ||
            catalog.parties.map((p) => p.id).toSet().length !=
                catalog.parties.length ||
            catalog.parties.any(
              (p) =>
                  p.election2027.status == 'withdrawn' &&
                  p.election2027.withdrawal == null,
            )) {
          continue;
        }
        return (catalog: catalog, raw: raw);
      } catch (_) {
        // Try the next edition if a new source is malformed.
      }
    }
    throw const FormatException('No valid political catalog');
  }
}
