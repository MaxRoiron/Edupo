import 'package:flutter/material.dart';
import '../game_theme.dart';
import 'game_button.dart';

/// Top bar of a game: leave button, progress (3/10) and score.
class PlayHeader extends StatelessWidget {
  const PlayHeader({
    super.key,
    required this.current,
    required this.total,
    required this.score,
    this.onClose,
  });
  final int current, total, score;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      GameButton.icon(
        icon: Icons.close_rounded,
        semanticLabel: 'Quitter la partie',
        onPressed: onClose,
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Semantics(
          label: 'Question $current sur $total',
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$current/$total', style: GameTheme.title(17)),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: current / total,
                    minHeight: 6,
                    backgroundColor: GameTheme.onTable.withValues(alpha: .15),
                    color: GameTheme.onTable,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(width: 16),
      Semantics(
        label: 'Score : $score',
        child: ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: GameTheme.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.star_rounded,
                  size: 18,
                  color: GameTheme.accent,
                ),
                const SizedBox(width: 6),
                Text(
                  '$score',
                  style: GameTheme.title(16, color: GameTheme.onSurface),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
