import 'package:flutter/material.dart';
import '../models/political_portraits.dart';
import '../theme/civic_theme.dart';
import 'political_components.dart';

class RepresentativePhoto extends StatelessWidget {
  const RepresentativePhoto(
    this.name, {
    super.key,
    this.media,
    this.color = Civic.blue,
  });
  final PoliticalPortrait? media;
  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final portrait = media ?? politicalPortraits[name];
    if (portrait == null) return const SizedBox.shrink();
    return Semantics(
      label: 'Photo de $name. Afficher le crédit photo.',
      button: true,
      child: Material(
        color: Color.lerp(Colors.white, color, .15),
        borderRadius: BorderRadius.circular(15),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _credits(context, portrait),
          child: SizedBox(
            key: const ValueKey('candidate-portrait'),
            width: 91,
            height: 101,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image(
                  image: ResizeImage(portrait.image, width: 240),
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,

                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: Civic.blue,
                    ),
                  ),
                ),
                const Positioned(
                  right: 5,
                  bottom: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xF0FFFFFF),
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(5),
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: Civic.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _credits(BuildContext context, PoliticalPortrait portrait) =>
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: Civic.paper,
        builder: (context) => SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
            shrinkWrap: true,
            children: [
              Text('Crédits photo', style: Civic.heading(23)),
              const SizedBox(height: 14),
              Text(name, style: Civic.heading(16)),
              const SizedBox(height: 3),
              Text(
                '${portrait.author} · ${portrait.license}',
                style: const TextStyle(color: Civic.muted),
              ),
              TextButton.icon(
                onPressed: () =>
                    openPoliticalSource(context, portrait.sourceUrl),
                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                label: Text(
                  portrait.licenseUrl.isEmpty
                      ? 'Voir la source'
                      : 'Voir la source et la licence',
                ),
              ),
            ],
          ),
        ),
      );
}
