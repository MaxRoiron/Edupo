part of '../structure_screen.dart';

class _InstitutionTile extends StatelessWidget {
  const _InstitutionTile({
    required this.institution,
    required this.selected,
    required this.onTap,
  });
  final StructureInstitution institution;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? const Color(0xFFF1EDFF) : const Color(0xFFF8F8F9),
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 33,
                height: 33,
                decoration: BoxDecoration(
                  color: selected ? _violet : Colors.white,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  _powerIcon(institution.power),
                  size: 19,
                  color: selected ? Colors.white : _violet,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      institution.name,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      institution.role,
                      style: const TextStyle(color: Civic.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.arrow_forward_rounded : Icons.add_rounded,
                size: 18,
                color: _violet,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

IconData _powerIcon(String power) => switch (power) {
  'Exécutif' => Icons.bolt_rounded,
  'Législatif' => Icons.edit_note_rounded,
  'Judiciaire' => Icons.balance_rounded,
  'Contrôle' => Icons.verified_user_outlined,
  _ => Icons.hub_outlined,
};

class _InstitutionDetail extends StatelessWidget {
  const _InstitutionDetail({super.key, required this.institution});
  final StructureInstitution institution;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: const Color(0xFFE9E4FA),
      borderRadius: BorderRadius.circular(25),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          institution.power.toUpperCase(),
          style: const TextStyle(
            color: _violet,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 7),
        Text(institution.name, style: Civic.heading(21)),
        const SizedBox(height: 9),
        Text(
          institution.detail,
          style: const TextStyle(color: _ink, fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .70),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome_outlined, size: 17, color: _violet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dans la pratique : ${institution.example}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: _ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    super.key,
    required this.icon,
    required this.label,
    required this.text,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: _ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          text,
          style: const TextStyle(
            color: _ink,
            fontSize: 13,
            height: 1.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}
