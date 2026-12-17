import 'package:flutter/material.dart';
import '../game_theme.dart';
import 'game_button.dart';

/// Page header for the game: optional back button, title, optional subtitle
/// and trailing widget (counter, score…).
class GameAppBar extends StatelessWidget {
  const GameAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.titleSize = 28,
  });
  final double titleSize;
  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (onBack != null) ...[
        GameButton.icon(
          icon: Icons.arrow_back_rounded,
          semanticLabel: 'Retour',
          onPressed: onBack,
        ),
        const SizedBox(width: 14),
      ],
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: GameTheme.title(titleSize)),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                style: GameTheme.body(14.5, color: GameTheme.onTableMuted),
              ),
            ],
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 12), trailing!],
    ],
  );
}
