import 'package:flutter/material.dart';
import '../game_theme.dart';
import 'game_button.dart';

/// Result shown on an answer once the player validated.
enum AnswerFeedback { none, correct, wrong }

/// One of the two answers (A / B).
class AnswerCard extends StatelessWidget {
  const AnswerCard({
    super.key,
    required this.letter,
    required this.text,
    required this.selected,
    required this.onTap,
    this.feedback = AnswerFeedback.none,
  });
  final String letter, text;
  final bool selected;
  final VoidCallback? onTap;
  final AnswerFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final fb = feedback;
    final fbColor = switch (fb) {
      AnswerFeedback.correct => GameTheme.success,
      AnswerFeedback.wrong => GameTheme.error,
      AnswerFeedback.none => null,
    };
    final markColor = fbColor ?? (selected ? GameTheme.accent : null);
    // Always white; only the right / wrong feedback tints the card.
    return GameButton.card(
      selected: selected,
      onPressed: onTap,
      tint: fbColor,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      semanticLabel:
          'Réponse $letter : $text'
          '${fb == AnswerFeedback.correct ? ', bonne réponse' : ''}'
          '${fb == AnswerFeedback.wrong ? ', mauvaise réponse' : ''}',
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: markColor ?? GameTheme.surfacePale,
              shape: BoxShape.circle,
            ),
            child: Text(
              letter,
              style: GameTheme.title(
                18,
                color: markColor == null
                    ? GameTheme.onSurface
                    : GameTheme.surface,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: GameTheme.body(16.5, weight: FontWeight.w700, height: 1.3),
            ),
          ),
          if (fb != AnswerFeedback.none) ...[
            const SizedBox(width: 10),
            Icon(
              fb == AnswerFeedback.correct
                  ? Icons.check_circle_rounded
                  : Icons.cancel_rounded,
              color: fbColor,
              size: 26,
            ),
          ],
        ],
      ),
    );
  }
}
