import 'package:flutter/material.dart';
import '../../../theme/civic_theme.dart';
import '../../game_theme.dart';
import '../../models/answer_option.dart';
import '../../models/reliability.dart';
import '../../widgets/answer_card.dart';
import '../../widgets/desk_background.dart';
import '../../widgets/desk_decor_config.dart';
import '../../widgets/play_header.dart';
import '../../widgets/question_card.dart';
import '../../widgets/sticky_note.dart';
import '../../widgets/game_button.dart';

/// Pure rendering of a multiple-choice question (2 to 4 answers, A–D). All state comes from the outside, so the
/// same view serves the static preview now and the real session later.
class ChoicePlayView extends StatelessWidget {
  const ChoicePlayView({
    super.key,
    required this.current,
    required this.total,
    required this.score,
    required this.prompt,
    required this.reliability,
    required this.options,
    required this.explanation,
    required this.correct,
    required this.selected,
    required this.validated,
    this.isLast = false,
    this.onSelect,
    this.onValidate,
    this.onNext,
    this.onClose,
  });

  final int current, total, score;
  final String prompt, explanation;

  /// 2 to 4 answers; letters come from each option's key.
  final List<AnswerOption> options;
  final Reliability reliability;

  /// Key of the right answer (`'A'`..`'D'`).
  final String correct;

  /// Key of the chosen answer or null when nothing is selected yet.
  final String? selected;

  /// The player confirmed: feedback and explanation are shown.
  final bool validated;

  /// Last question of the session (changes the "next" label).
  final bool isLast;
  final ValueChanged<String>? onSelect;
  final VoidCallback? onValidate, onNext;
  final VoidCallback? onClose;

  AnswerFeedback _feedback(String key) {
    if (!validated) return AnswerFeedback.none;
    if (key == correct) return AnswerFeedback.correct;
    if (key == selected) return AnswerFeedback.wrong;
    return AnswerFeedback.none;
  }

  Widget _answer(AnswerOption o) => AnswerCard(
    letter: o.key,
    text: o.text,
    selected: selected == o.key,
    feedback: _feedback(o.key),
    onTap: validated ? null : () => onSelect?.call(o.key),
  );

  @override
  Widget build(BuildContext context) {
    return DeskBackground(
      items: DeskLayouts.play,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: GameTheme.maxContentWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PlayHeader(
                    current: current,
                    total: total,
                    score: score,
                    onClose: onClose,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: Column(
                        children: [
                          QuestionCard(
                            prompt: prompt,
                            reliability: reliability,
                          ),
                          AnimatedSize(
                            duration: Civic.duration(context, true),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: validated
                                ? Padding(
                                    padding: const EdgeInsets.only(top: 16),
                                    child: StickyNote(text: explanation),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                          const SizedBox(height: 22),
                          for (var i = 0; i < options.length; i++) ...[
                            if (i > 0) const SizedBox(height: 14),
                            _answer(options[i]),
                          ],
                          const SizedBox(height: 6),
                        ],
                      ),
                    ),
                  ),
                  validated
                      ? GameButton(
                          label: isLast
                              ? 'Voir le résultat'
                              : 'Question suivante',
                          onPressed: onNext,
                        )
                      : GameButton(
                          label: 'Valider',
                          onPressed: selected == null ? null : onValidate,
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
