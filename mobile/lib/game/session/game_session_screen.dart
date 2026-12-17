import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/game_repository.dart';
import '../engines/game_registry.dart';
import '../game_theme.dart';
import '../models/game.dart';
import '../models/game_mode.dart';
import '../screens/game_end_view.dart';
import '../widgets/desk_background.dart';
import '../widgets/game_button.dart';
import 'game_session.dart';

/// Loads every game of the chosen mode tagged with one of [ids], shuffles
/// them and plays them one after the other, whatever their type.
class GameSessionScreen extends StatefulWidget {
  const GameSessionScreen({
    super.key,
    required this.mode,
    required this.ids,
    this.repository,
    this.registry,
    this.random,
  });
  final GameMode mode;

  /// Topic ids or party ids picked on the selection screen (= game tags).
  final List<String> ids;
  final GameRepository? repository;
  final GameRegistry? registry;
  final Random? random;

  @override
  State<GameSessionScreen> createState() => _GameSessionScreenState();
}

class _GameSessionScreenState extends State<GameSessionScreen> {
  late Future<List<Game>> _pool = _load();
  GameSession? _session;

  GameRegistry get _registry => widget.registry ?? GameRegistry.defaults;

  Future<List<Game>> _load() async {
    final all = await (widget.repository ?? GameRepository.instance).fetchGames(
      mode: widget.mode.id,
      tags: widget.ids,
    );
    return _registry.playable(all);
  }

  GameSession _newSession(List<Game> pool) =>
      GameSession(pool, random: widget.random);

  Future<void> _confirmQuit() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitter la partie ?'),
        content: const Text('Ta progression sera perdue.'),
        actions: [
          GameButton(
            label: 'Continuer',
            expand: false,
            onPressed: () => Navigator.pop(context, false),
          ),
          GameButton(
            label: 'Quitter',
            expand: false,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (quit == true && mounted) Navigator.of(context).pop();
  }

  void _home() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: GameTheme.table,
      body: FutureBuilder<List<Game>>(
        future: _pool,
        builder: (context, snap) {
          if (snap.hasError) {
            return _Notice(
              text: 'Impossible de charger les jeux.',
              action: 'Réessayer',
              onAction: () => setState(() => _pool = _load()),
              onBack: () => Navigator.of(context).maybePop(),
            );
          }
          if (!snap.hasData) {
            return const DeskBackground(
              child: Center(
                child: CircularProgressIndicator(color: GameTheme.onTable),
              ),
            );
          }
          final pool = snap.data!;
          if (pool.isEmpty) {
            return _Notice(
              text: 'Aucun jeu pour cette sélection.',
              action: 'Retour',
              onAction: () => Navigator.of(context).maybePop(),
              onBack: () => Navigator.of(context).maybePop(),
            );
          }
          final session = _session ??= _newSession(pool);
          return ListenableBuilder(
            listenable: session,
            builder: (context, _) {
              if (session.finished) {
                return GameEndView(
                  score: session.score,
                  total: session.maxScore,
                  onReplay: () => setState(() => _session = _newSession(pool)),
                  onHome: _home,
                );
              }
              // A fresh key per game: each one starts with a clean state.
              return KeyedSubtree(
                key: ValueKey('${session.hashCode}-${session.game.id}'),
                child: Builder(
                  builder: (context) => _registry.build(
                    context,
                    session.game,
                    GamePlayInfo(
                      current: session.current,
                      total: session.total,
                      score: session.score,
                      onCompleted: session.complete,
                      onClose: _confirmQuit,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.text,
    required this.action,
    required this.onAction,
    required this.onBack,
  });
  final String text, action;
  final VoidCallback onAction, onBack;

  @override
  Widget build(BuildContext context) => DeskBackground(
    child: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                text,
                textAlign: TextAlign.center,
                style: GameTheme.body(16, color: GameTheme.onTable),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 220,
                child: GameButton(label: action, onPressed: onAction),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
