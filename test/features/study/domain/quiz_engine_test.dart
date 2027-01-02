import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/study/domain/quiz_engine.dart";
import "package:mobile_testownik/features/study/domain/study_quiz.dart";
import "package:mobile_testownik/features/study/domain/study_settings.dart";

import "../study_test_helpers.dart";

void main() {
  _orderingAndShufflingTests();
  _answerCheckingTests();
  _repeatAndProgressTests();
  _edgeCaseAndRestoreTests();
}

List<List<String>> _collectShuffledOrder(StudyQuiz quiz, int seed) {
  final engine = QuizEngine(quiz: quiz, seed: seed);
  final sequence = <List<String>>[];
  while (!engine.isFinished) {
    final current = engine.currentQuestion!;
    expect(engine.currentQuestion, current);
    sequence.add(<String>[current.id, for (final answer in current.answers) answer.id]);
    engine.check(current.id, <String>["${current.id}-a0"]);
    engine.nextQuestion();
  }
  return sequence;
}

void _expectTrueFalseOrderPreserved(StudyQuiz quiz, int seed) {
  final engine = QuizEngine(quiz: quiz, seed: seed);
  while (!engine.isFinished) {
    final current = engine.currentQuestion!;
    expect(<String>[for (final a in current.answers) a.id], <String>["${current.id}-true", "${current.id}-false"]);
    engine.check(current.id, <String>["${current.id}-true"]);
    engine.nextQuestion();
  }
}

void _orderingAndShufflingTests() {
  group("ordering and shuffling", () {
    test("keeps quiz question and answer order when randomOrder is false", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildSingleChoiceQuestion("q1"),
          buildSingleChoiceQuestion("q2"),
          buildSingleChoiceQuestion("q3"),
        ],
      );
      final engine = QuizEngine(quiz: quiz, settings: const StudySettings(randomOrder: false), seed: 7);

      final visitedQuestions = <String>[];
      final answerOrders = <List<String>>[];

      while (!engine.isFinished) {
        final question = engine.currentQuestion!;
        visitedQuestions.add(question.id);
        answerOrders.add(<String>[for (final answer in question.answers) answer.id]);
        engine.check(question.id, <String>["${question.id}-a0"]);
        engine.nextQuestion();
      }

      expect(visitedQuestions, <String>["q1", "q2", "q3"]);
      expect(answerOrders, <List<String>>[
        <String>["q1-a0", "q1-a1", "q1-a2", "q1-a3"],
        <String>["q2-a0", "q2-a1", "q2-a2", "q2-a3"],
        <String>["q3-a0", "q3-a1", "q3-a2", "q3-a3"],
      ]);
    });

    test("shuffles questions and answers deterministically with an injectable seed", () {
      final questions = <StudyQuestion>[for (var i = 0; i < 8; i++) buildSingleChoiceQuestion("q$i", answerCount: 6)];
      final quiz = buildStudyQuiz(questions: questions);

      final firstRun = _collectShuffledOrder(quiz, 42);
      final secondRun = _collectShuffledOrder(quiz, 42);
      final differentSeedRun = _collectShuffledOrder(quiz, 99);

      expect(firstRun, secondRun);
      expect(firstRun, isNot(differentSeedRun));

      final originalQuestionIds = <String>[for (final q in questions) q.id];
      final shuffledQuestionIds = <String>[for (final item in firstRun) item.first];
      expect(shuffledQuestionIds, isNot(originalQuestionIds));
      expect(shuffledQuestionIds.toSet(), originalQuestionIds.toSet());

      final hasShuffledAnswers = firstRun.any((item) {
        final originalAnswerIds = <String>[for (var i = 0; i < 6; i++) "${item.first}-a$i"];
        return item.sublist(1).join(",") != originalAnswerIds.join(",");
      });
      expect(hasShuffledAnswers, isTrue);
    });

    test("never shuffles answer order for true_false questions even when randomOrder is true", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[for (var i = 0; i < 10; i++) buildTrueFalseQuestion("tf$i")],
      );

      for (var seed = 0; seed < 10; seed++) {
        _expectTrueFalseOrderPreserved(quiz, seed);
      }
    });
  });
}

void _answerCheckingTests() {
  group("answer checking", () {
    test("checks single-select answers accurately", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildSingleChoiceQuestion("q1", correctIndex: 1),
          buildSingleChoiceQuestion("q2", correctIndex: 1),
          buildSingleChoiceQuestion("q3", correctIndex: 1),
          buildSingleChoiceQuestion("q4", correctIndex: 1),
        ],
      );
      final engine = QuizEngine(
        quiz: quiz,
        settings: const StudySettings(randomOrder: false, repeatWrongAnswers: false),
      );

      final correct = engine.check("q1", const <String>["q1-a1"]);
      expect(correct.isCorrect, isTrue);
      expect(correct.correctAnswerIds, const <String>["q1-a1"]);
      expect(correct.nextQuestionId, "q2");
      engine.nextQuestion();

      final wrong = engine.check("q2", const <String>["q2-a0"]);
      expect(wrong.isCorrect, isFalse);
      engine.nextQuestion();

      final empty = engine.check("q3", const <String>[]);
      expect(empty.isCorrect, isFalse);
      engine.nextQuestion();

      final extraSelected = engine.check("q4", const <String>["q4-a1", "q4-a2"]);
      expect(extraSelected.isCorrect, isFalse);
      expect(extraSelected.nextQuestionId, isNull);
    });

    test("checks multi-select answers requiring all correct and no wrong options", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildMultiChoiceQuestion("m1"),
          buildMultiChoiceQuestion("m2"),
          buildMultiChoiceQuestion("m3"),
          buildMultiChoiceQuestion("m4"),
          buildMultiChoiceQuestion("m5"),
        ],
      );
      final engine = QuizEngine(
        quiz: quiz,
        settings: const StudySettings(randomOrder: false, repeatWrongAnswers: false),
      );

      final exactAnyOrder = engine.check("m1", const <String>["m1-a2", "m1-a0"]);
      expect(exactAnyOrder.isCorrect, isTrue);
      expect(exactAnyOrder.selectedAnswerIds, const <String>["m1-a2", "m1-a0"]);
      engine.nextQuestion();

      final deduplicated = engine.check("m2", const <String>["m2-a0", "m2-a0", "m2-a2"]);
      expect(deduplicated.isCorrect, isTrue);
      expect(deduplicated.selectedAnswerIds, const <String>["m2-a0", "m2-a2"]);
      engine.nextQuestion();

      final partial = engine.check("m3", const <String>["m3-a0"]);
      expect(partial.isCorrect, isFalse);
      engine.nextQuestion();

      final extraWrong = engine.check("m4", const <String>["m4-a0", "m4-a1", "m4-a2"]);
      expect(extraWrong.isCorrect, isFalse);
      engine.nextQuestion();

      final allWrong = engine.check("m5", const <String>["m5-a1", "m5-a3"]);
      expect(allWrong.isCorrect, isFalse);
    });

    test("accepts empty selection as correct for multiple_choice questions with zero correct answers", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildZeroCorrectMultiChoiceQuestion("z1"),
          buildZeroCorrectMultiChoiceQuestion("z2"),
        ],
      );
      final engine = QuizEngine(
        quiz: quiz,
        settings: const StudySettings(randomOrder: false, repeatWrongAnswers: false),
      );

      final emptyCorrect = engine.check("z1", const <String>[]);
      expect(emptyCorrect.isCorrect, isTrue);
      expect(emptyCorrect.correctAnswerIds, isEmpty);
      expect(emptyCorrect.selectedAnswerIds, isEmpty);
      engine.nextQuestion();

      final selectedWrong = engine.check("z2", const <String>["z2-a0"]);
      expect(selectedWrong.isCorrect, isFalse);
    });
  });
}

void _repeatAndProgressTests() {
  group("repeat wrong answers and progress", () {
    test("requeues a wrongly answered question until answered correctly the required number of times", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildSingleChoiceQuestion("q2")],
      );
      final engine = QuizEngine(quiz: quiz, settings: const StudySettings(randomOrder: false));

      final wrongQ1 = engine.check("q1", const <String>["q1-a1"]);
      expect(wrongQ1.isCorrect, isFalse);
      expect(wrongQ1.nextQuestionId, "q2");
      expect(
        engine.progress,
        const StudyProgress(
          totalQuestions: 2,
          answeredCount: 1,
          correctCount: 0,
          masteredCount: 0,
          remainingQuestions: 2,
        ),
      );
      expect(engine.progress.incorrectCount, 1);
      expect(engine.progress.masteredPercentage, 0);
      expect(engine.isFinished, isFalse);

      expect(engine.nextQuestion()?.id, "q2");
      final rightQ2 = engine.check("q2", const <String>["q2-a0"]);
      expect(rightQ2.isCorrect, isTrue);
      expect(rightQ2.nextQuestionId, "q1");
      expect(engine.progress.masteredCount, 1);
      expect(engine.progress.masteredPercentage, 50);
      expect(engine.progress.remainingQuestions, 1);

      expect(engine.nextQuestion()?.id, "q1");
      final firstRecovery = engine.check("q1", const <String>["q1-a0"]);
      expect(firstRecovery.isCorrect, isTrue);
      expect(firstRecovery.nextQuestionId, "q1");
      expect(engine.progress.masteredCount, 1);
      expect(engine.isFinished, isFalse);

      expect(engine.nextQuestion()?.id, "q1");
      final secondRecovery = engine.check("q1", const <String>["q1-a0"]);
      expect(secondRecovery.isCorrect, isTrue);
      expect(secondRecovery.nextQuestionId, isNull);
      expect(engine.isFinished, isTrue);
      expect(
        engine.progress,
        const StudyProgress(
          totalQuestions: 2,
          answeredCount: 4,
          correctCount: 3,
          masteredCount: 2,
          remainingQuestions: 0,
        ),
      );
      expect(engine.progress.masteredPercentage, 100);
      expect(engine.nextQuestion(), isNull);
      expect(engine.currentQuestion, isNull);
    });

    test("respects initialRepetitions and wrongAnswerRepetitions", () {
      final quiz = buildStudyQuiz(questions: <StudyQuestion>[buildSingleChoiceQuestion("q1")]);
      final engine = QuizEngine(
        quiz: quiz,
        settings: const StudySettings(randomOrder: false, initialRepetitions: 2, wrongAnswerRepetitions: 0),
      );

      engine.check("q1", const <String>["q1-a1"]);
      expect(engine.isFinished, isFalse);
      engine.nextQuestion();

      engine.check("q1", const <String>["q1-a0"]);
      expect(engine.isFinished, isFalse);
      engine.nextQuestion();

      engine.check("q1", const <String>["q1-a0"]);
      expect(engine.isFinished, isTrue);
      expect(engine.progress.masteredCount, 1);
      expect(engine.progress.answeredCount, 3);
      expect(engine.progress.correctCount, 2);
    });

    test("does not repeat wrong answers when repeatWrongAnswers is false", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildSingleChoiceQuestion("q2")],
      );
      final engine = QuizEngine(
        quiz: quiz,
        settings: const StudySettings(randomOrder: false, repeatWrongAnswers: false),
      );

      final wrong = engine.check("q1", const <String>["q1-a2"]);
      expect(wrong.isCorrect, isFalse);
      expect(wrong.nextQuestionId, "q2");
      expect(engine.progress.remainingQuestions, 1);
      expect(engine.progress.masteredCount, 0);

      expect(engine.nextQuestion()?.id, "q2");
      final right = engine.check("q2", const <String>["q2-a0"]);
      expect(right.isCorrect, isTrue);
      expect(right.nextQuestionId, isNull);
      expect(engine.isFinished, isTrue);
      expect(engine.progress.answeredCount, 2);
      expect(engine.progress.correctCount, 1);
      expect(engine.progress.masteredCount, 1);
      expect(engine.progress.masteredPercentage, 50);
    });

    test("caps attempts when maxQuestionRepetitions is configured and marks question mastered like web", () {
      final quiz = buildStudyQuiz(questions: <StudyQuestion>[buildSingleChoiceQuestion("q1")]);
      final engine = QuizEngine(
        quiz: quiz,
        settings: const StudySettings(randomOrder: false, maxQuestionRepetitions: 2),
      );

      engine.check("q1", const <String>["q1-a1"]);
      expect(engine.isFinished, isFalse);
      expect(engine.progress.masteredCount, 0);
      engine.nextQuestion();

      engine.check("q1", const <String>["q1-a1"]);
      expect(engine.isFinished, isTrue);
      expect(engine.progress.masteredCount, 1);
      expect(engine.progress.masteredPercentage, 100);
      expect(engine.progress.answeredCount, 2);
    });

    test("does not repeat a wrongly answered question immediately when other questions remain in random mode", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildSingleChoiceQuestion("q2")],
      );
      final engine = QuizEngine(quiz: quiz, seed: 11);
      final firstId = engine.currentQuestion!.id;
      final otherId = firstId == "q1" ? "q2" : "q1";

      final result = engine.check(firstId, <String>["$firstId-a1"]);
      expect(result.nextQuestionId, otherId);
      expect(engine.nextQuestion()?.id, otherId);
    });
  });
}

void _edgeCaseAndRestoreTests() {
  group("edge cases and restore", () {
    test("handles empty quiz gracefully", () {
      final engine = QuizEngine(quiz: buildStudyQuiz(questions: const <StudyQuestion>[]));

      expect(engine.isFinished, isTrue);
      expect(engine.currentQuestion, isNull);
      expect(engine.nextQuestion(), isNull);
      expect(
        engine.progress,
        const StudyProgress(
          totalQuestions: 0,
          answeredCount: 0,
          correctCount: 0,
          masteredCount: 0,
          remainingQuestions: 0,
        ),
      );
      expect(engine.progress.masteredPercentage, 0);
    });

    test("rejects unknown questions, unknown answers, duplicate checks, checks after finish and duplicate ids", () {
      final duplicateQuiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildSingleChoiceQuestion("q1")],
      );
      expect(() => QuizEngine(quiz: duplicateQuiz), throwsArgumentError);

      final engine = QuizEngine(
        quiz: buildStudyQuiz(questions: <StudyQuestion>[buildSingleChoiceQuestion("q1")]),
        settings: const StudySettings(randomOrder: false),
      );

      expect(() => engine.check("unknown", const <String>[]), throwsArgumentError);
      expect(() => engine.check("q1", const <String>["not-an-answer"]), throwsArgumentError);

      engine.check("q1", const <String>["q1-a0"]);
      expect(() => engine.check("q1", const <String>["q1-a0"]), throwsStateError);
      engine.nextQuestion();
      expect(() => engine.check("q1", const <String>["q1-a0"]), throwsStateError);
    });

    test("restores engine state from snapshot including queue order, repeat counters and answer order", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildSingleChoiceQuestion("q1"),
          buildSingleChoiceQuestion("q2"),
          buildSingleChoiceQuestion("q3"),
        ],
      );
      final engine = QuizEngine(quiz: quiz, seed: 5);
      final first = engine.currentQuestion!;
      engine.check(first.id, <String>["${first.id}-a1"]);
      final second = engine.nextQuestion()!;
      final savedOrder = <String>[for (final answer in second.answers) answer.id];

      final snapshot = engine.snapshot();
      final restored = QuizEngine.restore(quiz: quiz, snapshot: snapshot, seed: 999);

      expect(restored.currentQuestion?.id, second.id);
      expect(<String>[for (final answer in restored.currentQuestion!.answers) answer.id], savedOrder);
      expect(restored.progress, engine.progress);

      restored.check(second.id, <String>["${second.id}-a0"]);
      restored.nextQuestion();
      expect(restored.progress.masteredCount, 1);
      expect(restored.progress.remainingQuestions, 2);
    });

    test("builds engine state from server answer history and respects API repetition bounds", () {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildSingleChoiceQuestion("q1"),
          buildSingleChoiceQuestion("q2"),
          buildSingleChoiceQuestion("q3"),
        ],
      );
      final engine = QuizEngine.fromHistory(
        quiz: quiz,
        answers: const <StudyAnswerHistoryEntry>[
          StudyAnswerHistoryEntry(questionId: "q1", isCorrect: true),
          StudyAnswerHistoryEntry(questionId: "q2", isCorrect: false),
          StudyAnswerHistoryEntry(questionId: "deleted-q", isCorrect: true),
        ],
        settings: const StudySettings(randomOrder: false),
        currentQuestionId: "q3",
      );

      expect(engine.currentQuestion?.id, "q3");
      expect(
        engine.progress,
        const StudyProgress(
          totalQuestions: 3,
          answeredCount: 2,
          correctCount: 1,
          masteredCount: 1,
          remainingQuestions: 2,
        ),
      );

      engine.check("q3", const <String>["q3-a0"]);
      expect(engine.nextQuestion()?.id, "q2");

      expect(() => StudySettings(wrongAnswerRepetitions: -1), throwsAssertionError);

      final cappedSettingsEngine = QuizEngine(
        quiz: buildStudyQuiz(questions: <StudyQuestion>[buildSingleChoiceQuestion("q1")]),
        settings: const StudySettings(
          randomOrder: false,
          initialRepetitions: 2,
          wrongAnswerRepetitions: 0,
          maxQuestionRepetitions: 1,
        ),
      );
      cappedSettingsEngine.check("q1", const <String>["q1-a1"]);
      expect(cappedSettingsEngine.isFinished, isTrue);
      expect(cappedSettingsEngine.progress.masteredCount, 1);
    });
  });
}
