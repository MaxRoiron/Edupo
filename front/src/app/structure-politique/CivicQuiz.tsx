'use client';

import { useEffect, useRef, useState } from 'react';
import type { QuizQuestion } from './data';
import styles from './atlas.module.css';

export function CivicQuiz({ countryName, questions }: { countryName: string; questions: QuizQuestion[] }) {
  const [questionIndex, setQuestionIndex] = useState(0);
  const [selectedIndex, setSelectedIndex] = useState<number | null>(null);
  const [score, setScore] = useState(0);
  const [complete, setComplete] = useState(false);
  const shouldFocus = useRef(false);
  const questionRef = useRef<HTMLHeadingElement>(null);
  const resultRef = useRef<HTMLHeadingElement>(null);
  const question = questions[questionIndex];
  const answered = selectedIndex !== null;
  const correct = selectedIndex === question.correctIndex;

  useEffect(() => {
    if (!shouldFocus.current) return;
    if (complete) resultRef.current?.focus();
    else questionRef.current?.focus();
    shouldFocus.current = false;
  }, [questionIndex, complete]);

  function choose(index: number) {
    if (answered) return;
    setSelectedIndex(index);
    if (index === question.correctIndex) setScore(value => value + 1);
  }

  function advance() {
    if (!answered) return;
    shouldFocus.current = true;
    if (questionIndex === questions.length - 1) setComplete(true);
    else {
      setQuestionIndex(value => value + 1);
      setSelectedIndex(null);
    }
  }

  function restart() {
    shouldFocus.current = true;
    setQuestionIndex(0);
    setSelectedIndex(null);
    setScore(0);
    setComplete(false);
  }

  return <section id="quiz" className={styles.quizSection} aria-labelledby="quiz-title">
    <div className={styles.sectionHeading}><span className={styles.sectionIndex}>06 / À VOUS DE JOUER</span><h2 id="quiz-title">À votre <em>tour.</em></h2><p>Cinq questions pour vérifier ce que vous avez retenu du fonctionnement politique {countryName === 'France' ? 'en France' : 'aux États-Unis'}.</p></div>
    <div className={styles.quizLayout}>
      <div className={styles.quizSide}><span className={styles.quizSideMark} aria-hidden="true">?</span><p>Comprendre.<br />Choisir.<br /><em>Retenir.</em></p><div className={styles.quizSideFoot}><span>QUIZ CIVIQUE</span><span>{questions.length} QUESTIONS</span></div></div>
      <div className={styles.quizPanel}>
        {!complete ? <>
          <div className={styles.quizTop}><span>QUESTION {String(questionIndex + 1).padStart(2, '0')} / {String(questions.length).padStart(2, '0')}</span><span>Score {score}/{questions.length}</span></div>
          <progress className={styles.quizProgress} value={questionIndex + (answered ? 1 : 0)} max={questions.length} aria-label="Progression du quiz" />
          <h3 id="quiz-question" ref={questionRef} tabIndex={-1}>{question.question}</h3>
          <div className={styles.quizOptions} role="group" aria-labelledby="quiz-question">{question.options.map((option, index) => {
            const stateClass = answered && index === question.correctIndex ? styles.quizOptionCorrect : answered && index === selectedIndex ? styles.quizOptionWrong : '';
            return <button key={option} type="button" aria-pressed={selectedIndex === index} aria-disabled={answered} className={`${styles.quizOption} ${stateClass}`} onClick={() => choose(index)}><span className={styles.quizOptionLetter}>{String.fromCharCode(65 + index)}</span><span>{option}</span><span className={styles.quizOptionSymbol} aria-hidden="true">{answered && index === question.correctIndex ? '✓' : answered && index === selectedIndex ? '×' : '↗'}</span></button>;
          })}</div>
          {answered && <div className={`${styles.quizFeedback} ${correct ? styles.quizFeedbackCorrect : styles.quizFeedbackWrong}`} role="status"><strong>{correct ? 'Exact !' : 'Pas tout à fait.'}</strong><p>{question.explanation}</p></div>}
          <div className={styles.quizBottom}><span>{answered ? <a href={question.source} target="_blank" rel="noreferrer">Vérifier la réponse sur le site officiel ↗</a> : 'Choisissez une réponse.'}</span><button type="button" onClick={advance} disabled={!answered}>{questionIndex === questions.length - 1 ? 'Voir mon résultat' : 'Question suivante'} <span aria-hidden="true">→</span></button></div>
        </> : <div className={styles.quizResult}>
          <span className={styles.quizResultEyebrow}>PARCOURS TERMINÉ</span>
          <h3 ref={resultRef} tabIndex={-1}>{score}<small> / {questions.length}</small></h3>
          <p>{score === questions.length ? 'Tout juste. Vous avez les clés du système !' : score >= 3 ? 'Très bien joué. Les grandes lignes sont acquises.' : 'La politique se comprend pas à pas. Reprenez le guide, puis retentez le quiz.'}</p>
          <button type="button" onClick={restart}>Recommencer le quiz <span aria-hidden="true">↗</span></button>
        </div>}
      </div>
    </div>
  </section>;
}
