import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game_theme.dart';
import '../widgets/desk_background.dart';
import '../widgets/game_app_bar.dart';
import '../widgets/push_answer_card.dart';
import '../widgets/push_button.dart';
import '../widgets/push_surface.dart';

/// TEMPORARY: review page for [PushButton] (states and variants) and the
/// discreet [PushAnswerCard] proposal. Not part of the game flow.
class PushButtonGalleryScreen extends StatefulWidget {
  const PushButtonGalleryScreen({super.key});

  @override
  State<PushButtonGalleryScreen> createState() => _GalleryState();
}

class _GalleryState extends State<PushButtonGalleryScreen> {
  String? _picked = 'B';

  Widget _label(String t) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 6),
    child: Text(
      t.toUpperCase(),
      style: GameTheme.body(
        11,
        color: GameTheme.onTableMuted,
        weight: FontWeight.w800,
      ).copyWith(letterSpacing: 1.2),
    ),
  );

  Widget _variant(String name, PushVariant v) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(name, style: GameTheme.title(20)),
      _label('Repos'),
      PushButton(
        label: 'Valider',
        variant: v,
        onPressed: () {},
        preview: PushPreview.rest,
      ),
      _label('Appui (figé)'),
      PushButton(
        label: 'Valider',
        variant: v,
        onPressed: () {},
        preview: PushPreview.pressed,
      ),
      _label('Survol (web / desktop, figé)'),
      PushButton(
        label: 'Valider',
        variant: v,
        onPressed: () {},
        preview: PushPreview.hover,
      ),
      _label('Désactivé'),
      PushButton(label: 'Valider', variant: v, onPressed: null),
      _label('Interactif : touche-le'),
      PushButton(
        label: 'Rejouer',
        icon: Icons.replay_rounded,
        variant: v,
        onPressed: () {},
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: GameTheme.table,
      body: DeskBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: GameTheme.maxContentWidth,
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                children: [
                  GameAppBar(
                    title: 'Boutons',
                    subtitle: 'Aperçu provisoire',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(height: 22),
                  _variant('Primary', PushVariant.primary),
                  const SizedBox(height: 30),
                  _variant('Secondary', PushVariant.secondary),
                  const SizedBox(height: 30),
                  Text(
                    'Cartes de réponse (proposition)',
                    style: GameTheme.title(20),
                  ),
                  _label('Tranche fine 2–3 px · repos / sélectionnée / appui'),
                  PushAnswerCard(
                    letter: 'A',
                    text: 'Le Président de la République',
                    selected: _picked == 'A',
                    onTap: () => setState(() => _picked = 'A'),
                  ),
                  const SizedBox(height: 14),
                  PushAnswerCard(
                    letter: 'B',
                    text: 'Le président de l’Assemblée nationale',
                    selected: _picked == 'B',
                    onTap: () => setState(() => _picked = 'B'),
                  ),
                  const SizedBox(height: 14),
                  const PushAnswerCard(
                    letter: 'C',
                    text: 'Appui figé',
                    selected: false,
                    onTap: _noop,
                    preview: PushPreview.pressed,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void _noop() {}
