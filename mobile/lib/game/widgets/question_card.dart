import 'package:flutter/material.dart';
import '../game_theme.dart';
import '../models/reliability.dart';
import 'reliability_badge.dart';

/// Central card carrying the question.
class QuestionCard extends StatelessWidget {
  const QuestionCard({
    super.key,
    required this.prompt,
    required this.reliability,
    this.label = 'QUESTION',
    this.detail,
  });
  final String prompt, label;

  /// Optional line under the prompt (e.g. the instruction of a timeline).
  final String? detail;
  final Reliability reliability;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 26),
    decoration: BoxDecoration(
      color: GameTheme.surface,
      borderRadius: BorderRadius.circular(GameTheme.radius + 4),
      boxShadow: GameTheme.restShadow(),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: GameTheme.body(
                  11,
                  color: GameTheme.onSurfaceMuted,
                  weight: FontWeight.w800,
                ).copyWith(letterSpacing: 1.2),
              ),
            ),
            ReliabilityBadge(reliability),
          ],
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            prompt,
            style: GameTheme.title(24, color: GameTheme.onSurface),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 8),
          Text(
            detail!,
            style: GameTheme.body(15, color: GameTheme.onSurfaceMuted),
          ),
        ],
      ],
    ),
  );
}
