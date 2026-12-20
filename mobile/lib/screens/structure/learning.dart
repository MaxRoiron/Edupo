part of '../structure_screen.dart';

class _JourneyStep extends StatelessWidget {
  const _JourneyStep({
    required this.index,
    required this.step,
    required this.selected,
    required this.last,
    required this.onTap,
  });
  final int index;
  final StructureStep step;
  final bool selected;
  final bool last;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: InkWell(
      borderRadius: BorderRadius.circular(15),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 39,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: selected
                        ? _mint
                        : Colors.white.withValues(alpha: .17),
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: selected ? _ink : Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (!last)
                    Container(
                      width: 1.5,
                      height: 45,
                      color: Colors.white.withValues(alpha: .3),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      step.title,
                      style: TextStyle(
                        color: selected ? _mint : Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      step.summary,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .75),
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TerritoryLevel extends StatelessWidget {
  const _TerritoryLevel({
    required this.index,
    required this.level,
    required this.last,
  });
  final int index;
  final StructureLevel level;
  final bool last;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 51 - index * 4,
          height: 51 - index * 4,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: [
              _violet,
              const Color(0xFF9C7AF0),
              const Color(0xFFBE9CF1),
              _coral,
            ][index],
            shape: BoxShape.circle,
          ),
          child: Icon(
            [
              Icons.public,
              Icons.map_outlined,
              Icons.grid_view_rounded,
              Icons.place_outlined,
            ][index],
            color: Colors.white,
            size: 21,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level.title,
                  style: const TextStyle(
                    color: _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                Text(
                  level.subtitle,
                  style: const TextStyle(color: Civic.muted, fontSize: 11),
                ),
                const SizedBox(height: 7),
                Text(
                  'Exemple · ${level.example}',
                  style: const TextStyle(
                    color: _violet,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _TermTile extends StatelessWidget {
  const _TermTile({required this.term});
  final StructureTerm term;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          term.word,
          style: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          term.definition,
          style: const TextStyle(color: Civic.muted, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );
}

class _Sources extends StatelessWidget {
  const _Sources({required this.country, required this.checkedAt});
  final String checkedAt;
  final StructureCountry country;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xFFDFDAE8)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Eyebrow('POUR ALLER PLUS LOIN'),
        const SizedBox(height: 5),
        Text(
          'Sources officielles · repères actualisés le ${checkedAt.split("-").reversed.join("/")}',
          style: const TextStyle(color: Civic.muted, fontSize: 11),
        ),
        const SizedBox(height: 9),
        for (final source in country.sources)
          InkWell(
            onTap: () => openPoliticalSource(context, source.url),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      source.label,
                      style: const TextStyle(
                        color: _violet,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.open_in_new_rounded,
                    color: _violet,
                    size: 15,
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
