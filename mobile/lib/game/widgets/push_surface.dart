import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Frozen look used to review states side by side (gallery only).
enum PushPreview { rest, pressed, hover }

/// 3-layer "pushable" surface: shadow, edge (darker slice) and face.
/// The face sits [restLift] px above the edge, sinks to [pressLift] on press
/// and springs back on release. On web/desktop it rises to [hoverLift].
///
/// The face defines the size; the edge and shadow copy it exactly
/// (`Positioned.fill`), only their vertical offset differs. With [expand]
/// the face takes the full available width (needs a bounded width),
/// otherwise it hugs its content — even inside a stretching parent.
class PushSurface extends StatefulWidget {
  const PushSurface({
    super.key,
    required this.faceColor,
    required this.edgeColor,
    required this.builder,
    this.onPressed,
    this.radius = 18,
    this.restLift = 4,
    this.pressLift = 1,
    this.hoverLift = 6,
    this.hoverFaceColor,
    this.pressedFaceColor,
    this.pressedEdgeColor,
    this.faceBorder,
    this.preview,
    this.semanticLabel,
    this.selected,
    this.expand = false,
    this.sunk = false,
    this.settleDuration,
    this.colorDuration,
  });

  /// Duration of face / edge colour changes. Null: the face fades in 120 ms
  /// and the edge switches at once.
  final Duration? colorDuration;

  /// Stays pushed in (selected): the face sits on the edge (no slice, no
  /// shadow visible), whatever the hover / press state.
  final bool sunk;

  /// Duration of the move back to rest (and of sunk ↔ raised); defaults to a
  /// 500 ms spring.
  final Duration? settleDuration;

  /// True: the face fills the available width. False: it fits its content.
  final bool expand;

  /// Draws the content. `hovered` is true on web/desktop mouse-over,
  /// `pressed` while the pressed colours are shown (see [pressedFaceColor]).
  final Widget Function(BuildContext context, bool hovered, bool pressed)
  builder;
  final Color faceColor, edgeColor;
  final Color? hoverFaceColor;

  /// Optional colours of the face / edge while pressed. They stay visible a
  /// short moment after a tap so a quick click is still noticed.
  final Color? pressedFaceColor, pressedEdgeColor;
  final BoxBorder? faceBorder;
  final VoidCallback? onPressed;
  final double radius, restLift, pressLift, hoverLift;
  final PushPreview? preview;
  final String? semanticLabel;
  final bool? selected;

  @override
  State<PushSurface> createState() => _PushSurfaceState();
}

class _PushSurfaceState extends State<PushSurface> {
  static const _springBack = Cubic(0.3, 0.7, 0.4, 1.5);
  static const _pressedHold = Duration(milliseconds: 200);
  bool _pressed = false, _hovered = false, _holding = false;
  Timer? _holdTimer;

  bool get _enabled => widget.onPressed != null;

  double get _lift {
    if (widget.sunk) return 0;
    if (!_enabled) return widget.restLift;
    final p = widget.preview;
    if (p == PushPreview.pressed || _pressed) return widget.pressLift;
    if (p == PushPreview.hover || _hovered) return widget.hoverLift;
    return widget.restLift;
  }

  bool get _showPressed =>
      _enabled &&
      (widget.preview == PushPreview.pressed || _pressed || _holding);

  bool get _showHover =>
      _enabled && (widget.preview == PushPreview.hover || _hovered);

  (Duration, Curve) _motion(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return (Duration.zero, Curves.linear);
    }
    if (_pressed) return (const Duration(milliseconds: 120), Curves.easeOut);
    if (_hovered) return (const Duration(milliseconds: 200), Curves.easeOut);
    final settle = widget.settleDuration;
    if (settle != null) return (settle, Curves.easeOut);
    return (const Duration(milliseconds: 500), _springBack);
  }

  void _down() {
    if (!_enabled) return;
    HapticFeedback.lightImpact();
    setState(() => _pressed = true);
  }

  void _up() {
    if (_pressed) setState(() => _pressed = false);
  }

  void _tap() {
    if (widget.pressedFaceColor != null) {
      _holdTimer?.cancel();
      setState(() => _holding = true);
      _holdTimer = Timer(_pressedHold, () {
        if (mounted) setState(() => _holding = false);
      });
    }
    widget.onPressed?.call();
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    final (duration, curve) = _motion(context);
    final noMotion = MediaQuery.disableAnimationsOf(context);
    final enabled = _enabled;
    final pressed = _showPressed && widget.pressedFaceColor != null;
    final face = pressed
        ? widget.pressedFaceColor!
        : widget.hoverFaceColor != null && _showHover
        ? widget.hoverFaceColor!
        : widget.faceColor;
    final edge = pressed
        ? (widget.pressedEdgeColor ?? widget.edgeColor)
        : widget.edgeColor;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) {
          if (enabled) setState(() => _hovered = true);
        },
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _down(),
          onTapUp: (_) => _up(),
          onTapCancel: _up,
          onTap: enabled ? _tap : null,
          child: Padding(
            padding: EdgeInsets.only(top: widget.hoverLift, bottom: 3),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: _lift),
              duration: duration,
              curve: curve,
              // Align loosens the parent's constraints so the stack always
              // takes the face's size, never a larger forced one.
              builder: (context, lift, child) => Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. shadow
                    Positioned.fill(
                      child: Transform.translate(
                        offset: Offset(0, lift * .5),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .25),
                            borderRadius: radius,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .12),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    // 2. edge
                    Positioned.fill(
                      child: AnimatedContainer(
                        duration: noMotion
                            ? Duration.zero
                            : widget.colorDuration ?? Duration.zero,
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          color: edge,
                          borderRadius: radius,
                        ),
                      ),
                    ),
                    // 3. face
                    Transform.translate(
                      offset: Offset(0, -lift),
                      child: AnimatedContainer(
                        duration: noMotion
                            ? Duration.zero
                            : widget.colorDuration ??
                                  const Duration(milliseconds: 120),
                        curve: Curves.easeOut,
                        decoration: BoxDecoration(
                          color: face,
                          borderRadius: radius,
                          border: widget.faceBorder,
                        ),
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
              child: widget.expand
                  ? SizedBox(
                      width: double.infinity,
                      child: widget.builder(context, _showHover, pressed),
                    )
                  : widget.builder(context, _showHover, pressed),
            ),
          ),
        ),
      ),
    );
  }
}
