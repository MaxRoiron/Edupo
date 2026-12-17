import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../theme/civic_theme.dart';
import '../game_theme.dart';
import 'push_surface.dart';

enum PushVariant { primary, secondary }

/// Main action button of the game: a face resting on a slice that sinks when
/// pressed. Use it for primary actions only (Valider, Commencer, Rejouer,
/// Retour à l'accueil du jeu).
class PushButton extends StatelessWidget {
  const PushButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = PushVariant.primary,
    this.icon = Icons.arrow_forward_rounded,
    this.preview,
    this.expand = false,
  });

  /// True: full available width. False: fits its label (e.g. « Valider »).
  final bool expand;

  final String label;

  /// Null = disabled (dimmed, no animation).
  final VoidCallback? onPressed;
  final PushVariant variant;

  /// Trailing icon; null for none.
  final IconData? icon;

  /// Freezes a state for design review.
  final PushPreview? preview;

  static Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final primary = variant == PushVariant.primary;
    final enabled = onPressed != null;
    final baseFace = primary ? AppColors.frRed : GameTheme.surface;
    final baseEdge = primary
        ? _darken(AppColors.frRed, .17)
        : Color.lerp(GameTheme.surface, Civic.blue, .35)!;
    final content = primary ? AppColors.textOnDark : Civic.blue;

    // Disabled: same shapes, washed toward the table so nothing pops.
    Color dim(Color c) => Color.lerp(c, GameTheme.table, .6)!;
    final face = enabled ? baseFace : dim(baseFace);
    final edge = enabled ? baseEdge : dim(baseEdge);
    final fg = enabled ? content : content.withValues(alpha: .55);

    return PushSurface(
      faceColor: face,
      edgeColor: edge,
      hoverFaceColor: Color.lerp(baseFace, Colors.white, primary ? .1 : .0),
      radius: GameTheme.buttonRadius,
      onPressed: onPressed,
      preview: preview,
      expand: expand,
      builder: (context, hovered, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: GameTheme.body(16, color: fg, weight: FontWeight.w800),
                ),
              ),
              if (icon != null) ...[
                const SizedBox(width: 10),
                AnimatedSlide(
                  offset: Offset(hovered ? 4 / 20 : 0, 0),
                  duration: Civic.duration(context),
                  curve: Curves.easeOut,
                  child: Icon(icon, color: fg, size: 20),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
