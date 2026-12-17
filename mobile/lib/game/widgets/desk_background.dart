import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../game_theme.dart';
import 'desk_decor_config.dart';

/// Full-screen navy table with line drawings of desk objects around the
/// edges. The decor is purely decorative: not interactive, not announced.
class DeskBackground extends StatelessWidget {
  const DeskBackground({
    super.key,
    required this.child,
    this.items = DeskLayouts.home,
  });
  final Widget child;
  final List<DeskItem> items;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GameTheme.table,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: _DeskDecor(items: items)),
        child,
      ],
    ),
  );
}

class _DeskDecor extends StatelessWidget {
  const _DeskDecor({required this.items});
  final List<DeskItem> items;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, box) {
            final short = math.min(box.maxWidth, box.maxHeight);
            final unit = math.min(short, 520.0);
            return ClipRect(
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  for (final item in items)
                    Positioned(
                      left: item.x * box.maxWidth,
                      top: item.y * box.maxHeight,
                      child: FractionalTranslation(
                        translation: const Offset(-.5, -.5),
                        child: Transform.rotate(
                          angle: item.rotation,
                          child: SvgPicture.asset(
                            item.object.asset,
                            width: item.size * unit,
                            colorFilter: ColorFilter.mode(
                              GameTheme.decorStroke.withValues(
                                alpha: GameTheme.decorStroke.a * item.opacity,
                              ),
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
