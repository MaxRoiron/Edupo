import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/game.dart';
import 'game_repository.dart';

/// Reads every `assets/games/*.json` file (each one a JSON list of games).
class LocalGameRepository extends GameRepository {
  const LocalGameRepository({this.bundle});

  /// Defaults to [rootBundle].
  final AssetBundle? bundle;

  static const folder = 'assets/games/';

  Future<List<Game>> loadAll() async {
    final b = bundle ?? rootBundle;
    final manifest = await AssetManifest.loadFromAssetBundle(b);
    final files =
        manifest
            .listAssets()
            .where((p) => p.startsWith(folder) && p.endsWith('.json'))
            .toList()
          ..sort();
    return [
      for (final f in files)
        ...Game.parseList(jsonDecode(await b.loadString(f))),
    ];
  }

  @override
  Future<List<Game>> fetchGames({
    required String mode,
    required List<String> tags,
  }) async => filterGames(await loadAll(), mode: mode, tags: tags);
}
