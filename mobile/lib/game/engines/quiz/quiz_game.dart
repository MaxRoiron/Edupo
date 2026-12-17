import 'package:flutter/material.dart';
import '../../models/game.dart';
import '../../models/reliability.dart';
import '../game_registry.dart';
import 'choice_play_view.dart';

/// Game type `quiz`: one question, 2 to 4 answers. Keeps the selection state
/// and draws the existing [ChoicePlayView] (unchanged).
class QuizGame extends StatefulWidget {
  const QuizGame({
    super.key,
    required this.payload,
    required this.reliability,
    required this.info,
  });
  final QuizPayload payload;
  final Reliability reliability;
  final GamePlayInfo info;

  @override
  State<QuizGame> createState() => _QuizGameState();
}

class _QuizGameState extends State<QuizGame> {
  String? _selected;
  bool _validated = false;

  bool get _correct => _selected == widget.payload.correct;

  @override
  Widget build(BuildContext context) {
    final p = widget.payload;
    final info = widget.info;
    return ChoicePlayView(
      current: info.current,
      total: info.total,
      // The star shows as soon as the answer is validated.
      score: info.score + (_validated && _correct ? 1 : 0),
      prompt: p.prompt,
      reliability: widget.reliability,
      options: p.options,
      explanation: p.explanation,
      correct: p.correct,
      selected: _selected,
      validated: _validated,
      isLast: info.isLast,
      onSelect: (key) {
        if (!_validated) setState(() => _selected = key);
      },
      onValidate: () {
        if (_selected != null) setState(() => _validated = true);
      },
      onNext: () => info.onCompleted(_correct ? 1 : 0),
      onClose: info.onClose,
    );
  }
}
