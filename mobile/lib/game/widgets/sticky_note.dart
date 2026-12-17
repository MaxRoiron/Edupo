import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../game_theme.dart';

/// Short explanation shown like a post-it stuck under the question.
class StickyNote extends StatelessWidget {
  const StickyNote({super.key, required this.text, this.title = 'À retenir'});
  final String title, text;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // Only the paper is tilted: rotated text is rasterised by the engine
      // and looks pixelated, so the text itself stays upright.
      Positioned.fill(
        child: Transform.rotate(
          angle: -.012,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(GameTheme.surface, AppColors.accentOrange, .22),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(6),
                bottomRight: Radius.circular(6),
                bottomLeft: Radius.circular(22),
              ),
              boxShadow: GameTheme.restShadow(),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.push_pin_rounded,
                    size: 15,
                    color: GameTheme.onSurface,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    title.toUpperCase(),
                    style: GameTheme.body(
                      11,
                      weight: FontWeight.w800,
                      height: 1.1,
                    ).copyWith(letterSpacing: 1.1),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(text, style: GameTheme.body(14.5, height: 1.4)),
            ],
          ),
        ),
      ),
    ],
  );
}
