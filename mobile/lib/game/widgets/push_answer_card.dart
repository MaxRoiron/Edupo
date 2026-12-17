import 'package:flutter/material.dart';
import '../../theme/civic_theme.dart';
import '../game_theme.dart';
import 'push_surface.dart';

/// PROPOSAL (not wired in the game): discreet pushable answer card with a thin
/// 2–3 px slice, to compare with the current [AnswerCard].
class PushAnswerCard extends StatelessWidget {
  const PushAnswerCard({
    super.key,
    required this.letter,
    required this.text,
    required this.selected,
    required this.onTap,
    this.preview,
  });
  final String letter, text;
  final bool selected;
  final VoidCallback? onTap;
  final PushPreview? preview;

  @override
  Widget build(BuildContext context) {
    final edge = selected
        ? Color.lerp(GameTheme.accent, Colors.black, .35)!
        : Color.lerp(GameTheme.surface, Civic.blue, .3)!;
    return PushSurface(
      faceColor: GameTheme.surface,
      edgeColor: edge,
      radius: GameTheme.radius - 4,
      restLift: selected ? 1 : 3,
      pressLift: 1,
      hoverLift: 4,
      onPressed: onTap,
      preview: preview,
      selected: selected,
      semanticLabel: 'Réponse $letter : $text',
      faceBorder: Border.all(
        color: selected ? GameTheme.accent : Colors.transparent,
        width: 2.5,
      ),
      builder: (context, _, _) => Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? GameTheme.accent : GameTheme.surfacePale,
                shape: BoxShape.circle,
              ),
              child: Text(
                letter,
                style: GameTheme.title(
                  18,
                  color: selected ? GameTheme.surface : GameTheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                text,
                style: GameTheme.body(
                  16.5,
                  weight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
