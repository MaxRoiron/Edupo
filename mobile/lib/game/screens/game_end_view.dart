import 'package:flutter/material.dart';
import '../game_theme.dart';
import '../widgets/desk_background.dart';
import '../widgets/desk_decor_config.dart';
import '../widgets/game_button.dart';

/// Summary card shown once every question has been answered.
class GameEndView extends StatelessWidget {
  const GameEndView({
    super.key,
    required this.score,
    required this.total,
    this.onReplay,
    this.onHome,
  });
  final int score, total;
  final VoidCallback? onReplay, onHome;

  String get _message {
    final ratio = total == 0 ? 0 : score / total;
    if (ratio >= .8) return 'Excellent, tu maîtrises le sujet.';
    if (ratio >= .5) return 'Bien joué, encore un peu de pratique.';
    return 'Un bon début : rejoue pour progresser.';
  }

  @override
  Widget build(BuildContext context) => DeskBackground(
    items: DeskLayouts.home,
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: GameTheme.maxContentWidth,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                  decoration: BoxDecoration(
                    color: GameTheme.surface,
                    borderRadius: BorderRadius.circular(GameTheme.radius + 6),
                    boxShadow: GameTheme.liftedShadow(),
                  ),
                  child: Semantics(
                    label: 'Partie terminée. Score : $score sur $total.',
                    child: ExcludeSemantics(
                      child: Column(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: const BoxDecoration(
                              color: GameTheme.surfacePale,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.emoji_events_rounded,
                              size: 36,
                              color: GameTheme.accent,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'PARTIE TERMINÉE',
                            style: GameTheme.body(
                              11,
                              color: GameTheme.onSurfaceMuted,
                              weight: FontWeight.w800,
                            ).copyWith(letterSpacing: 1.2),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Text(
                                '$score',
                                style: GameTheme.title(
                                  64,
                                  color: GameTheme.onSurface,
                                ),
                              ),
                              Text(
                                ' / $total',
                                style: GameTheme.title(
                                  28,
                                  color: GameTheme.onSurfaceMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _message,
                            textAlign: TextAlign.center,
                            style: GameTheme.body(
                              15,
                              color: GameTheme.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                GameButton(
                  label: 'Rejouer',
                  icon: Icons.replay_rounded,
                  onPressed: onReplay,
                ),
                const SizedBox(height: 12),
                GameButton(
                  label: 'Retour à l’accueil du jeu',
                  icon: Icons.home_rounded,
                  onPressed: onHome,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
