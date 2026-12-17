import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/civic_theme.dart';

/// Tokens of the game module. Everything is derived from the app theme
/// (`AppColors` / `Civic`); nothing here introduces a new hue.
abstract final class GameTheme {
  /// The "desk": navy table the whole game sits on.
  static const table = AppColors.surfaceDark;

  /// Opaque card surface and its content colours.
  static const surface = AppColors.cardBackground;
  static const onSurface = Civic.ink;
  static const onSurfaceMuted = Civic.muted;
  static const surfacePale = Civic.pale;
  static const line = Civic.line;

  /// Text laid directly on the table.
  static const onTable = AppColors.textOnDark;
  static final onTableMuted = AppColors.textOnDark.withValues(alpha: .72);

  /// Selection accent, feedback colours.
  static const accent = AppColors.accentBlue;
  static const success = Civic.green;
  static const error = AppColors.frRed;

  /// Desk drawings: light stroke, very low opacity.
  static final decorStroke = AppColors.textOnDark.withValues(alpha: .11);

  static const radius = 22.0;
  static const buttonRadius = 18.0;
  static const maxContentWidth = 540.0;

  static TextStyle title(double size, {Color color = onTable}) =>
      Civic.heading(size, color: color);

  static TextStyle body(
    double size, {
    Color color = onSurface,
    FontWeight weight = FontWeight.w500,
    double height = 1.4,
  }) => TextStyle(
    fontFamily: 'Manrope',
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color,
  );

  static List<BoxShadow> restShadow() => [
    BoxShadow(
      color: Colors.black.withValues(alpha: .18),
      blurRadius: 8,
      offset: const Offset(0, 3),
    ),
  ];

  static List<BoxShadow> liftedShadow([Color halo = accent]) => [
    BoxShadow(
      color: halo.withValues(alpha: .45),
      blurRadius: 26,
      spreadRadius: 1,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: .3),
      blurRadius: 14,
      offset: const Offset(0, 8),
    ),
  ];
}
