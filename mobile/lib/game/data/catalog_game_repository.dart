import 'dart:async';

import '../../services/api_service.dart';
import '../../services/public_cache.dart';
import '../../repositories/political_repository.dart';
import '../../theme/political_identity.dart';
import '../models/game.dart';
import '../models/game_mode.dart';
import '../models/topic.dart';
import '../models/party.dart';
import 'game_snapshot.dart';
import 'game_repository.dart';
import 'local_game_repository.dart';

/// Validate all items together. A malformed pack must not erase playable games.
class GameEdition {
  GameEdition(this.revision, this.games, this.topics);
  final int revision;
  final List<Game> games;
  final List<Topic> topics;

  static GameEdition? parse(dynamic data) {
    if (data is! Map || data['schemaVersion'] != 1) return null;
    try {
      final topics = (data['topics'] as List)
          .map((t) => Topic.fromJson(t))
          .toList();
      if (topics.any((t) => t.id.isEmpty || t.label.isEmpty) ||
          topics.map((t) => t.id).toSet().length != topics.length ||
          (data['revision'] as int) < 1) {
        return null;
      }
      final topicIds = topics.map((topic) => topic.id).toSet();
      final games = <Game>[];
      final ids = <String>{};
      for (final items in (data['packs'] as Map).values) {
        for (final raw in items as List) {
          final game = Game.tryParse(raw);
          if (game == null ||
              game.id.isEmpty ||
              !ids.add(game.id) ||
              game.tags.isEmpty ||
              (game.mode == GameMode.structure &&
                  !topicIds.containsAll(game.tags))) {
            return null;
          }
          games.add(game);
        }
      }
      if (games.isEmpty || topics.isEmpty) return null;
      return GameEdition(
        data['revision'] as int,
        List.unmodifiable(games),
        List.unmodifiable(topics),
      );
    } on TypeError {
      return null;
    } on FormatException {
      return null;
    }
  }
}

class CatalogGameRepository extends LocalGameRepository {
  GameEdition? _edition;
  List<Party>? _parties;
  Future<void>? _refreshing;
  DateTime? _lastCheck;

  @override
  void prepare() {
    if (_refreshing != null ||
        (_lastCheck != null &&
            DateTime.now().difference(_lastCheck!) <
                const Duration(minutes: 5))) {
      return;
    }
    _refreshing = refresh().whenComplete(() => _refreshing = null);
  }

  int get _revision => _edition?.revision ?? bundledGamesRevision;

  late final Future<void> _ready = _readDisk();
  Future<List<Game>>? _localGames;

  Future<void> _readDisk() async {
    final cached = GameEdition.parse(
      await PublicCache.games.read().timeout(
        const Duration(milliseconds: 500),
        onTimeout: () => null,
      ),
    );
    if (cached != null && cached.revision > _revision) _edition = cached;
  }

  Future<void> refresh() async {
    _lastCheck = DateTime.now();
    final request = ApiService.getGameCatalog();
    // Start both public downloads together. Only cached data blocks selection.
    final parties = _loadParties();
    await _ready;
    final response = await request;
    final next = GameEdition.parse(response.data);
    if (response.success && next != null && next.revision > _revision) {
      _edition = next;
      unawaited(PublicCache.games.write(response.data!));
    }
    await parties;
  }

  Future<void> _loadParties() async {
    try {
      final catalog = await PoliticalRepository.instance.refresh();
      _parties = [
        for (final p in catalog.parties)
          Party(
            id: p.id,
            name: p.name,
            shortName: p.abbreviation,
            color: p.identity.color,
            orientation: p.identity.position,
          ),
      ];
    } catch (_) {
      // Keep the latest usable selection when no catalogue is available.
    }
  }

  @override
  Future<List<Topic>> getTopics() async {
    prepare();
    await _ready;
    return _edition?.topics ?? bundledTopics;
  }

  @override
  Future<List<Party>> getParties() async {
    prepare();
    final games = await loadAll();
    final tags = games
        .where((g) => g.mode == GameMode.parties)
        .expand((g) => g.tags)
        .toSet();
    final parties = {
      for (final p in bundledParties) p.id: p,
      for (final p in _parties ?? const <Party>[]) p.id: p,
    };
    return [
      for (final p in parties.values)
        if (tags.contains(p.id)) p,
    ];
  }

  @override
  Future<List<Game>> loadAll() async {
    await _ready;
    return _edition?.games ?? await (_localGames ??= super.loadAll());
  }

  @override
  Future<List<Game>> fetchGames({
    required String mode,
    required List<String> tags,
  }) async {
    final games = filterGames(await loadAll(), mode: mode, tags: tags);
    if (games.isEmpty && _edition != null) {
      return const LocalGameRepository().fetchGames(mode: mode, tags: tags);
    }
    return games;
  }
}
