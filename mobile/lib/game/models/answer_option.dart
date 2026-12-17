/// One selectable answer: a key (`A`..`D`) and its text.
class AnswerOption {
  const AnswerOption(this.key, this.text);
  final String key, text;

  static const maxOptions = 4;
  static const _keys = ['A', 'B', 'C', 'D'];

  /// Builds the option list from a payload map such as `{A: .., B: .., C: ..}`.
  /// The number of answers adapts automatically: only the keys present are
  /// shown (A–D, at most 4), in alphabetical order, empty texts ignored.
  static List<AnswerOption> fromChoices(Map<String, dynamic> choices) => [
    for (final k in _keys)
      if ((choices[k] as String?)?.trim().isNotEmpty ?? false)
        AnswerOption(k, (choices[k] as String).trim()),
  ];
}
