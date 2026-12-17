import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_theme.dart';
import '../../theme/civic_theme.dart';
import '../../widgets/civic_components.dart';
import '../game_theme.dart';
import '../models/game_mode.dart';
import 'party_select_screen.dart';
import 'topic_select_screen.dart';
import '../widgets/desk_background.dart';
import '../widgets/desk_decor_config.dart';
import '../widgets/game_app_bar.dart';
import '../widgets/push_surface.dart';

class _ModeInfo {
  const _ModeInfo(this.mode, this.title, this.text, this.pressedColor);
  final GameMode mode;
  final String title, text;

  /// Face colour while pressed (site blue / site red).
  final Color pressedColor;
}

const _modes = [
  _ModeInfo(
    GameMode.structure,
    'Structure politique',
    'Le fonctionnement de l’État français.',
    AppColors.frBlue,
  ),
  _ModeInfo(
    GameMode.parties,
    'Partis politiques',
    'Positions et histoire des partis.',
    AppColors.frRed,
  ),
];

/// Entry page of the game: "Choisis ton dossier". Each dossier is a pushable
/// button that opens its selection page directly.
/// Max width of the home content (header + cards), centered.
const _maxWidth = 480.0;

class GameHomeScreen extends StatelessWidget {
  const GameHomeScreen({super.key, this.onValidate});

  /// Called with the chosen mode; defaults to opening its selection page.
  final ValueChanged<GameMode>? onValidate;

  void _open(BuildContext context, GameMode mode) {
    final cb = onValidate;
    if (cb != null) {
      cb(mode);
      return;
    }
    Navigator.of(context).push(
      CivicPageRoute<void>(
        context: context,
        builder: (_) => mode == GameMode.structure
            ? const TopicSelectScreen()
            : const PartySelectScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
    child: DeskBackground(
      items: DeskLayouts.home,
      // The desk fills the whole screen (under the nav pill too); only the
      // content is inset. Bottom inset is handled in the scroll padding.
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            // The whole page (header + cards) scrolls as one block, so the
            // cards never slide under a fixed header on short windows.
            child: LayoutBuilder(
              builder: (context, box) {
                // Space taken at the bottom by the nav pill + system bar
                // (Scaffold.extendBody puts it in MediaQuery.padding).
                final bottomInset = MediaQuery.paddingOf(context).bottom;
                // One height for both cards, from the visible height.
                final cardHeight = ((box.maxHeight - bottomInset) * .17).clamp(
                  100.0,
                  160.0,
                );
                return CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        20,
                        16,
                        20,
                        16 + bottomInset,
                      ),
                      sliver: SliverFillRemaining(
                        hasScrollBody: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GameAppBar(
                              title: 'Développe ta connaissance politique',
                              // Shrinks on narrow windows, 32 at most.
                              titleSize: (box.maxWidth * .085).clamp(
                                24.0,
                                32.0,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final info in _modes) ...[
                                    _ModeCard(
                                      info: info,
                                      height: cardHeight,
                                      onTap: () => _open(context, info.mode),
                                    ),
                                    if (info != _modes.last)
                                      const SizedBox(height: 18),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.info,
    required this.height,
    required this.onTap,
  });
  final _ModeInfo info;

  /// Same for every card, derived from the screen height.
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PushSurface(
    faceColor: GameTheme.surface,
    edgeColor: Color.lerp(GameTheme.surface, Civic.blue, .35)!,
    radius: GameTheme.radius,
    onPressed: onTap,
    expand: true,
    pressedFaceColor: info.pressedColor,
    pressedEdgeColor: Color.lerp(info.pressedColor, Colors.black, .3),
    semanticLabel: '${info.title}. ${info.text}',
    builder: (context, _, pressed) => SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                info.title,
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: GameTheme.title(
                  22,
                  color: pressed ? AppColors.textOnDark : GameTheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                info.text,
                maxLines: 1,
                softWrap: false,
                textAlign: TextAlign.center,
                style: GameTheme.body(
                  14,
                  color: pressed
                      ? AppColors.textOnDark.withValues(alpha: .85)
                      : GameTheme.onSurfaceMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
