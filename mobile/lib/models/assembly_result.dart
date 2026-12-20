/// One ballot. A seat without a vote is not necessarily a declared non-voter.
class AssemblyResult {
  const AssemblyResult(this.summary, this.groups, this.seats);
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> groups;
  final List<Map<String, dynamic>> seats;

  factory AssemblyResult.fromJson(Map<String, dynamic> data) {
    final summary = Map<String, dynamic>.from(data['summary'] ?? {});
    final groups = List<Map<String, dynamic>>.from(data['groups'] ?? []);
    // Backward compatibility with full nominal responses.
    if (data['votes'] is List) {
      return AssemblyResult(
        summary,
        groups,
        List<Map<String, dynamic>>.from(data['votes']),
      );
    }
    final seats = <Map<String, dynamic>>[];
    final total = summary['totalSeats'] as int;
    if (total < 1 || total > 1000) {
      throw const FormatException('Effectif invalide');
    }
    const positions = {
      'pour': 'pour',
      'contre': 'contre',
      'abstentions': 'abstention',
      'seatsWithoutVote': 'non_votant',
    };
    for (final group in groups) {
      for (final entry in positions.entries) {
        final count = group[entry.key] as int;
        if (count < 0 || seats.length + count > total) {
          throw const FormatException('Groupe incohérent');
        }
        seats.addAll(
          List.filled(count, {
            'position': entry.value,
            'groupe': group['abbreviation'],
            'color': group['color'],
            'organeRef': group['organeRef'],
          }),
        );
      }
    }
    seats.addAll(
      List.filled(total - seats.length, const {
        'position': 'non_votant',
        'groupe': 'Non renseigné',
        'color': '#C8CCD2',
      }),
    );
    for (final e in positions.entries) {
      if (seats.where((s) => s['position'] == e.value).length !=
          summary[e.key]) {
        throw const FormatException('Décompte du scrutin incohérent');
      }
    }
    return AssemblyResult(summary, groups, seats);
  }
}
