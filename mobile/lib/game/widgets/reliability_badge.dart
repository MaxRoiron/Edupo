import 'package:flutter/material.dart';
import '../game_theme.dart';
import '../models/reliability.dart';

/// Small discreet badge showing how reliable a question is.
class ReliabilityBadge extends StatelessWidget {
  const ReliabilityBadge(this.reliability, {super.key});
  final Reliability reliability;

  @override
  Widget build(BuildContext context) {
    final green = reliability == Reliability.green;
    final color = green ? GameTheme.success : GameTheme.error;
    final label = green ? 'Vérifiable' : 'À vérifier';
    return Semantics(
      label: green
          ? 'Fiabilité : question vérifiable'
          : 'Fiabilité : question difficile à vérifier',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: Color.lerp(GameTheme.surface, color, .1),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: GameTheme.body(
                  11,
                  color: color,
                  weight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
