/// The two game modes. `id` is the value of the `mode` field sent by the
/// back (see [Game]).
enum GameMode {
  structure('structure_politique'),
  parties('partis_politiques');

  const GameMode(this.id);
  final String id;

  static GameMode fromId(String id) =>
      GameMode.values.firstWhere((m) => m.id == id);

  /// Null for an unknown mode.
  static GameMode? tryFromId(String id) {
    for (final m in GameMode.values) {
      if (m.id == id) return m;
    }
    return null;
  }
}
