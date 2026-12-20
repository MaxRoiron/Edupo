import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/law.dart';
import 'api_config.dart';
import 'api_service.dart';
import 'public_cache.dart';

/// Small public-data cache: instant tab revisits, always revalidated online.
class LawFeedCache {
  static final instance = LawFeedCache();
  static const maxEntries = 8;
  final Map<String, List<Law>> _pages = {};

  String _key(String group, String query) =>
      '${ApiConfig.baseUrl}\u0000$group\u0000$query';

  List<Law>? read(String group, String query) {
    final key = _key(group, query);
    final page = _pages.remove(key);
    if (page != null) _pages[key] = page;
    return page;
  }

  void write(String group, String query, List<Law> laws) {
    final key = _key(group, query);
    _pages.remove(key);
    _pages[key] = List.unmodifiable(laws);
    while (_pages.length > maxEntries) {
      _pages.remove(_pages.keys.first);
    }
  }

  void clear() => _pages.clear();
}

/// Reading the feed never waits for the scraper. Old requests cannot replace
/// a newer search, and a background update never discards paginated results.
class LawFeedController extends ChangeNotifier {
  LawFeedController({LawFeedCache? cache, bool Function()? canApplyUpdate})
    : _cache = cache ?? LawFeedCache.instance,
      _canApplyUpdate = canApplyUpdate ?? (() => true);

  static const pageSize = 25;
  final LawFeedCache _cache;
  final bool Function() _canApplyUpdate;
  List<Law> laws = const [];
  String group = 'pending';
  String query = '';
  bool loading = true;
  bool loadingMore = false;

  bool hasMore = false;
  bool updatesAvailable = false;
  bool partialFeed = false;
  String? error;

  int _version = 0;
  // The API offset counts raw rows, including texts moved between sections.
  int _nextOffset = 0;
  bool _disposed = false;
  DateTime? _lastRead;

  Future<void> resume() async {
    if (loading || loadingMore) return;
    if (_lastRead != null &&
        DateTime.now().difference(_lastRead!) < const Duration(minutes: 1)) {
      return;
    }
    await refresh(preservePosition: true);
  }

  Future<void> refresh({bool preservePosition = false}) {
    if (!preservePosition) updatesAvailable = false;
    return _load(preservePosition: preservePosition);
  }

  Future<void> select({String? group, String? query}) {
    final nextGroup = group ?? this.group;
    final nextQuery = query ?? this.query;
    if (nextGroup == this.group && nextQuery == this.query) {
      return Future.value();
    }
    this.group = nextGroup;
    this.query = nextQuery;
    laws = _cache.read(this.group, this.query) ?? const [];
    _nextOffset = 0;
    hasMore = false;
    return refresh();
  }

  Future<void> loadMore() {
    if (loading || loadingMore || !hasMore) return Future.value();
    return _load(more: true);
  }

  Future<void> _restore(PublicCache file, int version) async {
    final data = await file.read();
    if (_disposed ||
        version != _version ||
        !loading ||
        laws.isNotEmpty ||
        data is! List) {
      return;
    }
    try {
      laws = data
          .map((item) => Law.fromJson(Map<String, dynamic>.from(item)))
          .where((law) => group != 'pending' || law.isPending)
          .toList();
      notifyListeners();
    } catch (_) {
      // Discard an incompatible snapshot.
    }
  }

  static Object _snapshot(Law law) => (
    law.id,
    law.title,
    law.description,
    law.status,
    law.stage,
    law.stageDate,
    law.scheduledEvent,
    law.scheduledDate,
    law.category,
    law.voteDate,
    law.publishedAt,
    law.scrutinId,
    law.readings.join(),
    law.sourceUrl,
    law.officialTitle,
    law.descriptionSourceUrl,
  );

  Future<void> _load({bool more = false, bool preservePosition = false}) async {
    final version = ++_version;
    final requestedGroup = group;
    final requestedQuery = query;
    final offset = more ? _nextOffset : 0;
    if (!more && laws.isEmpty) {
      laws = _cache.read(group, query) ?? const [];
    }
    error = null;
    loading = !more;
    loadingMore = more;
    notifyListeners();
    final disk = switch (group) {
      'voted' => PublicCache.voted,
      'ordinances' => PublicCache.ordinances,
      _ => PublicCache.pending,
    };
    if (!more && query.isEmpty && laws.isEmpty) {
      unawaited(_restore(disk, version));
    }
    try {
      final response = await ApiService.getAllLaws(
        group: requestedGroup,
        query: requestedQuery,
        offset: offset,
        limit: pageSize,
      );
      if (_disposed || version != _version) return;
      if (!response.success) {
        error = laws.isEmpty
            ? response.message
            : 'Actualisation impossible. Les textes affichés peuvent être anciens.';
        return;
      }
      final raw = (response.data!['list'] as List).cast<Map<String, dynamic>>();
      partialFeed = response.partialFeed || (more && partialFeed);
      final rows = raw;
      final items = rows.map(Law.fromJson).toList(growable: false);
      if (more) {
        final ids = laws.map((law) => law.id).toSet();
        laws = List.unmodifiable([
          ...laws,
          ...items.where((law) => ids.add(law.id)),
        ]);
      } else {
        _lastRead = DateTime.now();
        _cache.write(requestedGroup, requestedQuery, items);
        if (requestedQuery.isEmpty) {
          unawaited(disk.write(rows));
        }
        // Resuming the app must read the database even when the server's
        // scraper cache is fresh. Do not replace a list being browsed.
        if (preservePosition &&
            (_nextOffset > pageSize || !_canApplyUpdate())) {
          if (laws.length < items.length ||
              (_nextOffset <= pageSize && laws.length != items.length) ||
              !listEquals(
                laws.take(items.length).map(_snapshot).toList(),
                items.map(_snapshot).toList(),
              )) {
            updatesAvailable = true;
          }
          return;
        }
        laws = List.unmodifiable(items);
      }
      _nextOffset = offset + raw.length;
      hasMore = raw.length == pageSize;
    } catch (_) {
      if (!_disposed && version == _version) {
        error = 'Les données reçues sont invalides. Réessayez.';
      }
    } finally {
      if (!_disposed && version == _version) {
        loading = loadingMore = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
