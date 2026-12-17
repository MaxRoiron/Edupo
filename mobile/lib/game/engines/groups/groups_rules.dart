import '../../models/game.dart';

/// Pure rules of the groups game (no widget), unit-tested.
abstract final class GroupsRules {
  /// Zone `z` is the real group `z` (zones show the group names). Returns,
  /// per zone, how many of its concepts belong to that group.
  static List<int> zoneScores(
    List<List<String>> zones,
    List<GroupDef> groups,
  ) => [
    for (var z = 0; z < zones.length; z++)
      zones[z].where((id) => groups[z].items.any((i) => i.id == id)).length,
  ];

  /// Validation is allowed once every group holds exactly its number of
  /// concepts (which also means the pile is empty).
  static bool countsMatch(List<int> counts, List<GroupDef> groups) {
    for (var z = 0; z < groups.length; z++) {
      if (counts[z] != groups[z].items.length) return false;
    }
    return true;
  }
}
