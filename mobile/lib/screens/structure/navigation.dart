part of '../structure_screen.dart';

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.8,
      color: _violet,
    ),
  );
}

class _CountryButton extends StatelessWidget {
  const _CountryButton({
    required this.country,
    required this.selected,
    required this.onTap,
  });
  final StructureCountry country;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? _ink : Colors.white,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
          child: Row(
            children: [
              Text(country.flag, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  country.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : _ink,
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

class _CountryHero extends StatelessWidget {
  const _CountryHero({
    super.key,
    required this.country,
    required this.showAtlas,
  });
  final bool showAtlas;
  final StructureCountry country;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xff162747),
      borderRadius: BorderRadius.circular(24),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showAtlas)
            TerritoryAtlas(code: country.code, profiles: country.territories)
          else
            const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  country.system,
                  style: const TextStyle(
                    color: _mint,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  country.headline,
                  style: Civic.heading(27, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final _Section selected;
  final ValueChanged<_Section> onSelect;
  static const _labels = <_Section, String>{
    _Section.map: 'Institutions',
    _Section.election: 'Élections',
    _Section.law: 'Une loi',
    _Section.territory: 'Territoires',
    _Section.learn: 'Lexique + quiz',
  };
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 7,
    runSpacing: 8,
    children: [
      for (final section in _Section.values)
        Semantics(
          button: true,
          selected: selected == section,
          child: Material(
            color: selected == section ? _violet : Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onSelect(section),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Text(
                  _labels[section]!,
                  style: TextStyle(
                    color: selected == section ? Colors.white : _ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.number,
    required this.title,
    required this.subtitle,
  });
  final String number;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Eyebrow('EXPLORER  /  $number'),
      const SizedBox(height: 7),
      Text(title, style: Civic.heading(27)),
      const SizedBox(height: 6),
      Text(
        subtitle,
        style: const TextStyle(color: Civic.muted, fontSize: 13, height: 1.45),
      ),
    ],
  );
}
