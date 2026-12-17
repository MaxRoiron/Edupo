import 'package:flutter/material.dart';
import '../../theme/civic_theme.dart';
import '../game_theme.dart';
import 'push_surface.dart';

/// The one button style of the game, taken from the home dossier cards:
/// white face, large rounded corners, coloured slice underneath for relief,
/// dark bold text.
///
/// By default it never changes colour (pressed, hovered or selected):
/// pressing only sinks the face into its slice and [selected] keeps it fully
/// pushed in. The only colour it can take is [tint], reserved for states that
/// carry information (right / wrong answer).
///
/// [GameButton.card] with `inverted: true` (selection lists) is dark at rest
/// and turns white, pushed in, when [selected]. Its content reads its text
/// colours from [GameCardColors.of] so they follow the face.
class GameButton extends StatelessWidget {
  /// Text button (optional leading [icon]). Long labels wrap on several lines.
  const GameButton({
    super.key,
    required String this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.semanticLabel,
  }) : child = null,
       padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
       radius = GameTheme.buttonRadius,
       minHeight = 56,
       selected = false,
       tint = null,
       watermark = null,
       inverted = false,
       _compact = false;

  /// Card-like button with free content (answers, list entries).
  const GameButton.card({
    super.key,
    required Widget this.child,
    required this.onPressed,
    this.selected = false,
    this.tint,
    this.radius = GameTheme.radius,
    this.padding = const EdgeInsets.all(16),
    this.semanticLabel,
    this.watermark,
    this.inverted = false,
  }) : label = null,
       icon = null,
       expand = true,
       minHeight = 0,
       _compact = false;

  /// Round icon-only button (back, close).
  const GameButton.icon({
    super.key,
    required IconData this.icon,
    required this.onPressed,
    required String this.semanticLabel,
  }) : label = null,
       child = null,
       expand = false,
       padding = EdgeInsets.zero,
       radius = 22,
       minHeight = 44,
       selected = false,
       tint = null,
       watermark = null,
       inverted = false,
       _compact = true;

  final String? label;
  final IconData? icon;
  final Widget? child;

  /// Null = disabled: same white button, faded.
  final VoidCallback? onPressed;

  /// True: full available width. False: fits its content.
  final bool expand;
  final bool selected;

  /// Feedback colour (right / wrong answer) for the border and slice.
  final Color? tint;
  final double radius, minHeight;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final bool _compact;

  /// Large decorative mark (icon, logo…) behind a card's content, on the
  /// right, partly cut by the edge. Drawn as a faint silhouette in the text
  /// colour, so any widget works (Icon, Image).
  final Widget? watermark;

  /// Card only: dark face at rest, white face when [selected].
  final bool inverted;

  static Color get _edge => Color.lerp(GameTheme.surface, Civic.blue, .35)!;

  static const _selectMotion = Duration(milliseconds: 120);
  static const _invertMotion = Duration(milliseconds: 150);

  // Inverted card at rest: night blue a step above the page, darker slice.
  static const _darkFace = Color(0xFF1E2A44);
  static const _darkEdge = Color(0xFF111A2C);
  static final _darkBorder = Colors.white.withValues(alpha: .10);

  @override
  Widget build(BuildContext context) {
    final t = tint;
    final dark = inverted && !selected;
    final surface = PushSurface(
      faceColor: t != null
          ? Color.lerp(GameTheme.surface, t, .12)!
          : dark
          ? _darkFace
          : GameTheme.surface,
      edgeColor: t != null
          ? Color.lerp(t, Colors.black, .25)!
          : dark
          ? _darkEdge
          : _edge,
      faceBorder: t != null
          ? Border.all(color: t, width: 2.5)
          : inverted
          // Same width in both states so the content never shifts.
          ? Border.all(
              color: dark ? _darkBorder : _darkBorder.withValues(alpha: 0),
            )
          : null,
      radius: radius,
      restLift: _compact ? 3 : 4,
      sunk: selected,
      settleDuration: inverted
          ? _invertMotion
          : child != null
          ? _selectMotion
          : null,
      colorDuration: inverted ? _invertMotion : null,
      pressLift: 1,
      hoverLift: _compact ? 4 : 6,
      expand: expand,
      onPressed: onPressed,
      selected: selected,
      semanticLabel: semanticLabel ?? label,
      builder: (context, _, _) => _content(context),
    );
    // Disabled action buttons fade (e.g. Valider before any choice). Cards
    // locked after validation stay fully visible to show the feedback.
    final fade = onPressed == null && child == null;
    return fade ? Opacity(opacity: .45, child: surface) : surface;
  }

  Widget _content(BuildContext context) {
    if (_compact) {
      return SizedBox.square(
        dimension: minHeight,
        child: Icon(icon, color: GameTheme.onSurface, size: 22),
      );
    }
    final c = child;
    if (c != null) {
      if (!inverted) return _card(c, GameCardColors.light);
      // 0 = dark (rest), 1 = light (selected); text and watermark follow
      // the face colour.
      return TweenAnimationBuilder<double>(
        tween: Tween(end: selected ? 1 : 0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : _invertMotion,
        curve: Curves.easeOut,
        builder: (context, v, _) => _card(c, GameCardColors.lerp(v)),
      );
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: padding,
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, color: GameTheme.onSurface, size: 20),
              const SizedBox(width: 10),
            ],
            Flexible(
              child: Text(
                label!,
                textAlign: TextAlign.center,
                style: GameTheme.body(
                  16,
                  color: GameTheme.onSurface,
                  weight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The watermark on the right is clipped by the card's corners.
  Widget _card(Widget c, GameCardColors colors) {
    final mark = watermark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          if (mark != null)
            Positioned.fill(
              child: _Watermark(
                mark: mark,
                color: colors.text.withValues(alpha: .07),
              ),
            ),
          Padding(
            padding: padding,
            child: _GameCardScope(colors: colors, child: c),
          ),
        ],
      ),
    );
  }
}

/// Text colours of a [GameButton.card]'s content.
class GameCardColors {
  const GameCardColors({required this.text, required this.muted});
  final Color text, muted;

  /// White face.
  static const light = GameCardColors(
    text: GameTheme.onSurface,
    muted: GameTheme.onSurfaceMuted,
  );

  /// Dark face of an inverted card at rest.
  static final dark = GameCardColors(
    text: Colors.white,
    muted: Colors.white.withValues(alpha: .70),
  );

  /// 0 = [dark], 1 = [light].
  static GameCardColors lerp(double t) => GameCardColors(
    text: Color.lerp(dark.text, light.text, t)!,
    muted: Color.lerp(dark.muted, light.muted, t)!,
  );

  /// Colours of the enclosing card; [light] outside any card.
  static GameCardColors of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_GameCardScope>()?.colors ??
      light;
}

class _GameCardScope extends InheritedWidget {
  const _GameCardScope({required this.colors, required super.child});
  final GameCardColors colors;

  @override
  bool updateShouldNotify(_GameCardScope old) =>
      old.colors.text != colors.text || old.colors.muted != colors.muted;
}

/// Faint, rotated, oversized mark on the right of a card (~1.3× its height,
/// about a third cut by the edge). Decorative only: no semantics, no hits.
class _Watermark extends StatelessWidget {
  const _Watermark({required this.mark, required this.color});
  final Widget mark;
  final Color color;

  static const _angle = -12 * 3.1415926535 / 180;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = box.maxHeight * 1.3;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -size / 3,
                top: (box.maxHeight - size) / 2,
                width: size,
                height: size,
                child: Transform.rotate(
                  angle: _angle,
                  child: ColorFiltered(
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                    child: FittedBox(child: mark),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
