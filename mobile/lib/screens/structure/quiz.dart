part of '../structure_screen.dart';

/// Progress belongs to the selected country and survives changes of section.
class _QuizProgress {
  int index = 0, score = 0;
  int? answer;
  bool complete = false;
}

class _QuizPanel extends StatefulWidget {
  const _QuizPanel(this.quizzes, this.progress);
  final List<StructureQuiz> quizzes;
  final _QuizProgress progress;
  @override
  State<_QuizPanel> createState() => _QuizPanelState();
}

class _QuizPanelState extends State<_QuizPanel> {
  void _answerQuiz(int index, StructureQuiz quiz) {
    if (widget.progress.answer != null) return;
    setState(() {
      widget.progress.answer = index;
      if (index == quiz.correct) widget.progress.score++;
    });
  }

  void _advanceQuiz(int total) {
    setState(() {
      if (widget.progress.index + 1 == total) {
        widget.progress.complete = true;
      } else {
        widget.progress.index++;
        widget.progress.answer = null;
      }
    });
  }

  void _restartQuiz() => setState(() {
    widget.progress.index = 0;
    widget.progress.answer = null;
    widget.progress.score = 0;
    widget.progress.complete = false;
  });

  @override
  Widget build(BuildContext context) {
    final quizzes = widget.quizzes;
    final quiz = quizzes[widget.progress.index];
    final answered = widget.progress.answer != null;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Civic.pale,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Eyebrow(
            widget.progress.complete
                ? 'PARCOURS TERMINÉ'
                : 'QUESTION ${widget.progress.index + 1} / ${quizzes.length}',
          ),
          const SizedBox(height: 9),
          LinearProgressIndicator(
            value: widget.progress.complete
                ? 1
                : (widget.progress.index + 1) / quizzes.length,
            minHeight: 6,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: Colors.white,
            color: _violet,
            semanticsLabel: 'Progression du quiz',
          ),
          if (widget.progress.complete) ...[
            const SizedBox(height: 18),
            Text('Ton résultat', style: Civic.heading(23)),
            const SizedBox(height: 7),
            Semantics(
              liveRegion: true,
              child: Text(
                '${widget.progress.score} / ${quizzes.length} bonnes réponses',
                style: Civic.heading(30, color: _violet),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tu peux recommencer pour explorer les institutions à ton rythme.',
              style: TextStyle(color: _ink, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _restartQuiz,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Recommencer'),
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(quiz.question, style: Civic.heading(23)),
            const SizedBox(height: 15),
            for (var i = 0; i < quiz.answers.length; i++) ...[
              Semantics(
                button: true,
                selected: widget.progress.answer == i,
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: answered ? null : () => _answerQuiz(i, quiz),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: answered && i == quiz.correct
                          ? const Color(0xFFDAF5E9)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: answered && i == quiz.correct
                            ? const Color(0xFF59BA90)
                            : widget.progress.answer == i
                            ? _violet
                            : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          answered && i == quiz.correct
                              ? Icons.check_circle_rounded
                              : widget.progress.answer == i
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          size: 19,
                          color: answered && i == quiz.correct
                              ? Civic.green
                              : _violet,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            quiz.answers[i],
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: _ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (i < quiz.answers.length - 1) const SizedBox(height: 8),
            ],
            if (answered) ...[
              const SizedBox(height: 14),
              Semantics(
                liveRegion: true,
                child: Text(
                  widget.progress.answer == quiz.correct
                      ? 'Bravo, c’est juste !'
                      : 'Pas tout à fait. La bonne réponse est en vert.',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _ink,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                quiz.explanation,
                style: const TextStyle(color: _ink, height: 1.4),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () => openPoliticalSource(context, quiz.sourceUrl),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Source : ${quiz.sourceLabel}',
                          style: const TextStyle(
                            color: _violet,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.open_in_new_rounded,
                        size: 16,
                        color: _violet,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _advanceQuiz(quizzes.length),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(
                    widget.progress.index + 1 == quizzes.length
                        ? 'Voir mon résultat'
                        : 'Question suivante',
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
