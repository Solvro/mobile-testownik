import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_store.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quizzes_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_local_source_providers.dart";
import "package:mobile_testownik/features/study/data/study_session_providers.dart";
import "package:mobile_testownik/features/study/domain/study_quiz.dart";
import "package:mobile_testownik/features/study/domain/study_session_models.dart";
import "package:mobile_testownik/features/study/domain/study_settings.dart";

import "../study_test_helpers.dart";

final _uuidV4Pattern = RegExp(
  r"^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$",
  caseSensitive: false,
);

void main() {
  ProviderContainer createContainer({
    required Map<String, StudyQuiz> quizzes,
    FakeMonotonicClock? clock,
    StudySettings settings = const StudySettings(randomOrder: false),
    SessionIdGenerator? idGenerator,
  }) {
    final testClock = clock ?? FakeMonotonicClock();
    return ProviderContainer.test(
      overrides: [
        studySettingsProvider.overrideWithValue(settings),
        studyClockProvider.overrideWithValue(testClock),
        studyQuizLoaderProvider.overrideWithValue((quizId) async => quizzes[quizId]),
        if (idGenerator != null) studySessionIdGeneratorProvider.overrideWithValue(idGenerator),
      ],
    );
  }

  List<T> captureEvents<T>(Stream<T> stream) {
    final events = <T>[];
    final subscription = stream.listen(events.add);
    addTearDown(() async {
      await subscription.cancel();
    });
    return events;
  }

  group("start and local quiz loading", () {
    test("starts a quiz session with a generated UUID v4 and emits StudySessionStarted", () async {
      final quiz = buildStudyQuiz();
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz});
      final events = captureEvents(container.read(studySessionEventsProvider));

      expect(container.read(studySessionProvider), isNull);

      await container.read(studySessionProvider.notifier).start(quiz.id, StudyMode.quiz);
      await pumpEventQueue();

      final session = container.read(studySessionProvider)!;
      expect(session.sessionId, matches(_uuidV4Pattern));
      expect(session.quizId, quiz.id);
      expect(session.quizTitle, quiz.title);
      expect(session.quizVersion, quiz.version);
      expect(session.mode, StudyMode.quiz);
      expect(session.currentQuestion?.id, "q1");
      expect(session.selectedAnswerIds, isEmpty);
      expect(session.lastCheckResult, isNull);
      expect(session.isFinished, isFalse);
      expect(events, hasLength(1));
      expect(events.single, isA<StudySessionStarted>());
    });

    test("accepts an existing server sessionId in start and rejects an empty one", () async {
      final quiz = buildStudyQuiz();
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz});
      final events = captureEvents(container.read(studySessionEventsProvider));
      final notifier = container.read(studySessionProvider.notifier);

      await expectLater(notifier.start(quiz.id, StudyMode.quiz, sessionId: ""), throwsArgumentError);

      await notifier.start(quiz.id, StudyMode.quiz, sessionId: "server-session-42");
      await pumpEventQueue();

      final session = container.read(studySessionProvider)!;
      expect(session.sessionId, "server-session-42");
      expect((events.single as StudySessionStarted).sessionId, "server-session-42");
    });

    test("loads downloaded quiz via quizzesLocalSourceProvider and maps single and multiple questions", () async {
      final store = InMemoryQuizStore();
      addTearDown(store.dispose);
      final localSource = InMemoryQuizzesLocalSource(store);
      await localSource.upsert(
        const LocalQuiz(
          meta: LocalQuizMeta(serverId: "local-1", title: "Fizyka", version: 4),
          questions: <LocalQuestion>[
            LocalQuestion(
              serverId: "lq-1",
              order: 0,
              text: "Single",
              type: "single_choice",
              answers: <LocalAnswer>[
                LocalAnswer(serverId: "la-1", order: 0, text: "A", isCorrect: true),
                LocalAnswer(serverId: "la-2", order: 1, text: "B", isCorrect: false),
              ],
            ),
            LocalQuestion(
              serverId: "lq-2",
              order: 1,
              text: "Multi",
              type: "multiple_choice",
              explanation: "Because",
              answers: <LocalAnswer>[
                LocalAnswer(serverId: "la-3", order: 0, text: "C", isCorrect: true),
                LocalAnswer(serverId: "la-4", order: 1, text: "D", isCorrect: true),
              ],
            ),
            LocalQuestion(
              serverId: "lq-3",
              order: 2,
              text: "True or false",
              type: "true_false",
              answers: <LocalAnswer>[
                LocalAnswer(serverId: "la-5", order: 0, text: "Prawda", isCorrect: true),
                LocalAnswer(serverId: "la-6", order: 1, text: "Fałsz", isCorrect: false),
              ],
            ),
            LocalQuestion(
              serverId: "lq-4",
              order: 3,
              text: "Open",
              type: "open",
              openMatching: "similar",
              answers: <LocalAnswer>[LocalAnswer(serverId: "la-7", order: 0, text: "42", isCorrect: true)],
            ),
          ],
        ),
      );

      final container = ProviderContainer.test(
        overrides: [
          quizzesLocalSourceProvider.overrideWithValue(localSource),
          studySettingsProvider.overrideWithValue(const StudySettings(randomOrder: false)),
        ],
      );

      await container.read(studySessionProvider.notifier).start("local-1", StudyMode.quiz);
      final session = container.read(studySessionProvider)!;
      expect(session.quizTitle, "Fizyka");
      expect(session.quizVersion, 4);
      expect(session.currentQuestion?.id, "lq-1");
      expect(session.currentQuestion?.type, StudyQuestionType.singleChoice);
      expect(session.currentQuestion?.isMultipleChoice, isFalse);

      container.read(studySessionProvider.notifier).selectAnswer("la-1");
      container.read(studySessionProvider.notifier).check();
      container.read(studySessionProvider.notifier).next();

      final second = container.read(studySessionProvider)!.currentQuestion!;
      expect(second.id, "lq-2");
      expect(second.type, StudyQuestionType.multipleChoice);
      expect(second.isMultipleChoice, isTrue);
      expect(second.explanation, "Because");

      final mapped = studyQuizFromLocal((await localSource.readByServerId("local-1"))!);
      expect(mapped.questions[2].type, StudyQuestionType.trueFalse);
      expect(mapped.questions[3].type, StudyQuestionType.open);
      expect(mapped.questions[3].openMatching, StudyOpenMatching.similar);
    });

    test("throws StudyQuizNotFoundException when quiz is missing locally", () async {
      final container = createContainer(quizzes: const <String, StudyQuiz>{});

      await expectLater(
        container.read(studySessionProvider.notifier).start("missing", StudyMode.quiz),
        throwsA(isA<StudyQuizNotFoundException>()),
      );
      expect(container.read(studySessionProvider), isNull);
    });
  });

  group("quiz mode flow, timing and AnswerRecorded events", () {
    test("supports single and multi-select, monotonic timing and broadcast events", () async {
      final quiz = buildStudyQuiz(
        version: 5,
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildMultiChoiceQuestion("q2")],
      );
      final clock = FakeMonotonicClock();
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz}, clock: clock);

      final subscriberA = captureEvents(container.read(answerRecordedEventsProvider));
      final subscriberB = captureEvents(container.read(answerRecordedEventsProvider));

      final notifier = container.read(studySessionProvider.notifier);
      await notifier.start(quiz.id, StudyMode.quiz);
      final sessionId = container.read(studySessionProvider)!.sessionId;

      notifier.selectAnswer("q1-a1");
      notifier.selectAnswer("q1-a0");
      expect(container.read(studySessionProvider)!.selectedAnswerIds, const <String>["q1-a0"]);

      clock.advance(const Duration(seconds: 12, milliseconds: 500));
      expect(notifier.currentQuestionElapsed, const Duration(seconds: 12, milliseconds: 500));

      final firstResult = notifier.check();
      expect(firstResult?.isCorrect, isTrue);
      expect(notifier.check(), isNull);

      clock.advance(const Duration(seconds: 40));
      expect(notifier.currentQuestionElapsed, Duration.zero);
      expect(container.read(studySessionProvider)!.totalStudyTime, const Duration(seconds: 12, milliseconds: 500));

      notifier.next();
      expect(container.read(studySessionProvider)!.currentQuestion?.id, "q2");
      expect(container.read(studySessionProvider)!.selectedAnswerIds, isEmpty);
      expect(container.read(studySessionProvider)!.lastCheckResult, isNull);

      notifier.selectAnswer("q2-a0");
      notifier.selectAnswer("q2-a1");
      notifier.selectAnswer("q2-a1");
      notifier.selectAnswer("q2-a2");
      expect(container.read(studySessionProvider)!.selectedAnswerIds, const <String>["q2-a0", "q2-a2"]);

      clock.advance(const Duration(seconds: 75));
      final secondResult = notifier.check();
      expect(secondResult?.isCorrect, isTrue);
      expect(secondResult?.nextQuestionId, isNull);

      notifier.next();
      await pumpEventQueue();

      final finishedState = container.read(studySessionProvider)!;
      expect(finishedState.isFinished, isTrue);
      expect(finishedState.progress.answeredCount, 2);
      expect(finishedState.progress.correctCount, 2);
      expect(finishedState.progress.masteredPercentage, 100);
      expect(finishedState.totalStudyTime, const Duration(seconds: 87, milliseconds: 500));

      expect(subscriberA, hasLength(2));
      expect(subscriberB, subscriberA);

      final firstEvent = subscriberA[0];
      expect(firstEvent.sessionId, sessionId);
      expect(firstEvent.quizId, quiz.id);
      expect(firstEvent.quizVersion, 5);
      expect(firstEvent.mode, StudyMode.quiz);
      expect(firstEvent.questionId, "q1");
      expect(firstEvent.selectedAnswers, const <String>["q1-a0"]);
      expect(firstEvent.isCorrect, isTrue);
      expect(firstEvent.elapsedSeconds, 12);
      expect(firstEvent.nextQuestion, "q2");

      final secondEvent = subscriberA[1];
      expect(secondEvent.sessionId, sessionId);
      expect(secondEvent.questionId, "q2");
      expect(secondEvent.selectedAnswers, const <String>["q2-a0", "q2-a2"]);
      expect(secondEvent.isCorrect, isTrue);
      expect(secondEvent.elapsedSeconds, 75);
      expect(secondEvent.nextQuestion, isNull);
    });

    test("rejects selecting an answer id that does not belong to the current question", () async {
      final quiz = buildStudyQuiz(questions: <StudyQuestion>[buildSingleChoiceQuestion("q1")]);
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz});
      final notifier = container.read(studySessionProvider.notifier);

      await notifier.start(quiz.id, StudyMode.quiz);
      expect(() => notifier.selectAnswer("non-existent"), throwsArgumentError);
    });

    test("allows checking empty selection on multiple_choice questions with zero correct answers", () async {
      final quiz = buildStudyQuiz(questions: <StudyQuestion>[buildZeroCorrectMultiChoiceQuestion("z1")]);
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz});
      final recorded = captureEvents(container.read(answerRecordedEventsProvider));
      final notifier = container.read(studySessionProvider.notifier);

      await notifier.start(quiz.id, StudyMode.quiz);
      expect(container.read(studySessionProvider)!.canCheck, isTrue);

      final result = notifier.check();
      await pumpEventQueue();

      expect(result?.isCorrect, isTrue);
      expect(result?.selectedAnswerIds, isEmpty);
      expect(recorded, hasLength(1));
      expect(recorded.single.selectedAnswers, isEmpty);
      expect(recorded.single.isCorrect, isTrue);
      expect(recorded.single.isSkipped, isFalse);
    });

    test("supports explicit skip in quiz mode and emits AnswerRecorded with isSkipped", () async {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildSingleChoiceQuestion("q2")],
      );
      final clock = FakeMonotonicClock();
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz}, clock: clock);
      final recorded = captureEvents(container.read(answerRecordedEventsProvider));
      final notifier = container.read(studySessionProvider.notifier);

      await notifier.start(quiz.id, StudyMode.quiz);
      expect(container.read(studySessionProvider)!.canSkip, isTrue);

      clock.advance(const Duration(seconds: 6));
      final skipped = notifier.skip();
      await pumpEventQueue();

      expect(skipped?.questionId, "q1");
      expect(skipped?.isCorrect, isFalse);
      expect(skipped?.selectedAnswerIds, isEmpty);
      expect(skipped?.nextQuestionId, "q2");

      final afterSkip = container.read(studySessionProvider)!;
      expect(afterSkip.currentQuestion?.id, "q2");
      expect(afterSkip.selectedAnswerIds, isEmpty);
      expect(afterSkip.lastCheckResult, isNull);
      expect(afterSkip.progress.incorrectCount, 1);
      expect(afterSkip.progress.remainingQuestions, 2);
      expect(afterSkip.totalStudyTime, const Duration(seconds: 6));

      expect(recorded, hasLength(1));
      expect(recorded.single.questionId, "q1");
      expect(recorded.single.selectedAnswers, isEmpty);
      expect(recorded.single.isCorrect, isFalse);
      expect(recorded.single.isSkipped, isTrue);
      expect(recorded.single.elapsedSeconds, 6);
      expect(recorded.single.nextQuestion, "q2");

      notifier.selectAnswer("q2-a0");
      notifier.check();
      expect(container.read(studySessionProvider)!.canSkip, isFalse);
      expect(notifier.skip(), isNull);
    });

    test("pauses and resumes timer without counting background time", () async {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildSingleChoiceQuestion("q2")],
      );
      final clock = FakeMonotonicClock();
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz}, clock: clock);
      final recorded = captureEvents(container.read(answerRecordedEventsProvider));
      final notifier = container.read(studySessionProvider.notifier);

      await notifier.start(quiz.id, StudyMode.quiz);
      clock.advance(const Duration(seconds: 5));
      notifier.pauseTimer();
      notifier.pauseTimer();
      expect(notifier.isTimerPaused, isTrue);

      clock.advance(const Duration(minutes: 2));
      expect(notifier.currentQuestionElapsed, const Duration(seconds: 5));
      expect(notifier.currentTotalStudyTime, const Duration(seconds: 5));

      notifier.resumeTimer();
      notifier.resumeTimer();
      expect(notifier.isTimerPaused, isFalse);
      clock.advance(const Duration(seconds: 4));

      notifier.selectAnswer("q1-a0");
      notifier.check();
      await pumpEventQueue();

      expect(recorded.single.elapsedSeconds, 9);
      expect(container.read(studySessionProvider)!.totalStudyTime, const Duration(seconds: 9));

      notifier.pauseTimer();
      clock.advance(const Duration(seconds: 30));
      notifier.resumeTimer();
      clock.advance(const Duration(seconds: 15));
      expect(notifier.currentQuestionElapsed, Duration.zero);

      notifier.next();
      clock.advance(const Duration(seconds: 3));
      expect(notifier.currentQuestionElapsed, const Duration(seconds: 3));
    });
  });

  group("flashcards mode", () {
    test("supports Umiem and Jeszcze nie actions with repeat logic and events", () async {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("c1"), buildSingleChoiceQuestion("c2")],
      );
      final clock = FakeMonotonicClock();
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz}, clock: clock);
      final recorded = captureEvents(container.read(answerRecordedEventsProvider));

      final notifier = container.read(studySessionProvider.notifier);
      await notifier.start(quiz.id, StudyMode.flashcards);

      clock.advance(const Duration(seconds: 4));
      notifier.markNotYet();
      expect(container.read(studySessionProvider)!.currentQuestion?.id, "c2");
      expect(container.read(studySessionProvider)!.progress.incorrectCount, 1);

      clock.advance(const Duration(seconds: 3));
      notifier.markKnown();
      expect(container.read(studySessionProvider)!.currentQuestion?.id, "c1");
      expect(container.read(studySessionProvider)!.progress.masteredCount, 1);

      clock.advance(const Duration(seconds: 2));
      notifier.markKnown();
      expect(container.read(studySessionProvider)!.currentQuestion?.id, "c1");

      clock.advance(const Duration(seconds: 5));
      notifier.markKnown();
      await pumpEventQueue();

      final finished = container.read(studySessionProvider)!;
      expect(finished.isFinished, isTrue);
      expect(finished.progress.correctCount, 3);
      expect(finished.progress.incorrectCount, 1);
      expect(finished.progress.masteredPercentage, 100);
      expect(finished.totalStudyTime, const Duration(seconds: 14));

      expect(recorded, hasLength(4));
      expect(recorded[0].mode, StudyMode.flashcards);
      expect(recorded[0].questionId, "c1");
      expect(recorded[0].isCorrect, isFalse);
      expect(recorded[0].selectedAnswers, isEmpty);
      expect(recorded[0].elapsedSeconds, 4);
      expect(recorded[0].nextQuestion, "c2");
      expect(recorded[3].nextQuestion, isNull);
    });

    test("switches between quiz and flashcards within the same session without resetting progress or timer", () async {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildSingleChoiceQuestion("q1"),
          buildSingleChoiceQuestion("q2"),
          buildSingleChoiceQuestion("q3"),
        ],
      );
      final clock = FakeMonotonicClock();
      final container = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz}, clock: clock);
      final recorded = captureEvents(container.read(answerRecordedEventsProvider));
      final notifier = container.read(studySessionProvider.notifier);

      await notifier.start(quiz.id, StudyMode.quiz, sessionId: "shared-session-1");
      notifier.selectAnswer("q1-a1");
      clock.advance(const Duration(seconds: 4));

      notifier.switchMode(StudyMode.flashcards);
      final asFlashcards = container.read(studySessionProvider)!;
      expect(asFlashcards.sessionId, "shared-session-1");
      expect(asFlashcards.mode, StudyMode.flashcards);
      expect(asFlashcards.currentQuestion?.id, "q1");
      expect(asFlashcards.selectedAnswerIds, isEmpty);
      expect(notifier.currentQuestionElapsed, const Duration(seconds: 4));

      clock.advance(const Duration(seconds: 3));
      notifier.markKnown();

      notifier.switchMode(StudyMode.quiz);
      final backToQuiz = container.read(studySessionProvider)!;
      expect(backToQuiz.sessionId, "shared-session-1");
      expect(backToQuiz.mode, StudyMode.quiz);
      expect(backToQuiz.currentQuestion?.id, "q2");
      expect(backToQuiz.progress.masteredCount, 1);

      clock.advance(const Duration(seconds: 5));
      notifier.selectAnswer("q2-a0");
      notifier.check();

      // Switching to flashcards after check() advances cleanly past the checked question.
      notifier.switchMode(StudyMode.flashcards);
      final afterCheckedSwitch = container.read(studySessionProvider)!;
      expect(afterCheckedSwitch.mode, StudyMode.flashcards);
      expect(afterCheckedSwitch.currentQuestion?.id, "q3");
      expect(afterCheckedSwitch.lastCheckResult, isNull);

      clock.advance(const Duration(seconds: 2));
      notifier.markKnown();
      await pumpEventQueue();

      final finished = container.read(studySessionProvider)!;
      expect(finished.isFinished, isTrue);
      expect(finished.totalStudyTime, const Duration(seconds: 14));
      expect(recorded.map((event) => event.sessionId).toSet(), <String>{"shared-session-1"});
      expect(recorded.map((event) => event.mode).toList(), <StudyMode>[
        StudyMode.flashcards,
        StudyMode.quiz,
        StudyMode.flashcards,
      ]);
    });
  });

  group("lifecycle, reset without leaks and restore", () {
    test("end and discard clear state, emit lifecycle events and leak no state into next session", () async {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[buildSingleChoiceQuestion("q1"), buildSingleChoiceQuestion("q2")],
      );
      final clock = FakeMonotonicClock();
      var counter = 0;
      final container = createContainer(
        quizzes: <String, StudyQuiz>{quiz.id: quiz},
        clock: clock,
        idGenerator: () => "session-${++counter}",
      );
      final events = captureEvents(container.read(studySessionEventsProvider));

      final notifier = container.read(studySessionProvider.notifier);

      await notifier.start(quiz.id, StudyMode.quiz);
      clock.advance(const Duration(seconds: 15));
      notifier.selectAnswer("q1-a1");
      notifier.check();
      notifier.end();
      await pumpEventQueue();

      expect(container.read(studySessionProvider), isNull);
      expect(notifier.currentSnapshot, isNull);
      expect(notifier.currentTotalStudyTime, Duration.zero);
      expect(notifier.currentQuestionElapsed, Duration.zero);
      expect(events.last, const StudySessionEnded(sessionId: "session-1", quizId: "quiz-1"));

      await notifier.start(quiz.id, StudyMode.quiz);
      final freshAfterEnd = container.read(studySessionProvider)!;
      expect(freshAfterEnd.sessionId, "session-2");
      expect(freshAfterEnd.currentQuestion?.id, "q1");
      expect(freshAfterEnd.selectedAnswerIds, isEmpty);
      expect(freshAfterEnd.lastCheckResult, isNull);
      expect(freshAfterEnd.progress.answeredCount, 0);
      expect(freshAfterEnd.progress.correctCount, 0);
      expect(freshAfterEnd.progress.remainingQuestions, 2);
      expect(freshAfterEnd.totalStudyTime, Duration.zero);
      expect(freshAfterEnd.lastQuestionElapsed, isNull);

      clock.advance(const Duration(seconds: 7));
      notifier.selectAnswer("q1-a0");
      notifier.discard();
      await pumpEventQueue();

      expect(container.read(studySessionProvider), isNull);
      expect(events.last, const StudySessionDiscarded(sessionId: "session-2", quizId: "quiz-1"));

      await notifier.start(quiz.id, StudyMode.quiz);
      final freshAfterDiscard = container.read(studySessionProvider)!;
      expect(freshAfterDiscard.sessionId, "session-3");
      expect(freshAfterDiscard.selectedAnswerIds, isEmpty);
      expect(freshAfterDiscard.totalStudyTime, Duration.zero);
      expect(freshAfterDiscard.progress.answeredCount, 0);

      notifier.selectAnswer("q1-a1");
      notifier.check();
      final wrongCountInSession3 = container.read(studySessionProvider)!.progress.answeredCount;
      expect(wrongCountInSession3, 1);

      await notifier.start(quiz.id, StudyMode.quiz);
      final freshAfterDirectRestart = container.read(studySessionProvider)!;
      expect(freshAfterDirectRestart.sessionId, "session-4");
      expect(freshAfterDirectRestart.selectedAnswerIds, isEmpty);
      expect(freshAfterDirectRestart.lastCheckResult, isNull);
      expect(freshAfterDirectRestart.progress.answeredCount, 0);
      expect(freshAfterDirectRestart.totalStudyTime, Duration.zero);

      notifier.selectAnswer("q1-a0");
      final checkInSession4 = notifier.check()!;
      expect(checkInSession4.isCorrect, isTrue);
      expect(checkInSession4.nextQuestionId, "q2");
      expect(container.read(studySessionProvider)!.progress.masteredCount, 1);
    });

    test("restores a saved session after restart with preserved progress, repeats and study time", () async {
      final quiz = buildStudyQuiz(
        questions: <StudyQuestion>[
          buildSingleChoiceQuestion("q1"),
          buildSingleChoiceQuestion("q2"),
          buildSingleChoiceQuestion("q3"),
        ],
      );
      final firstClock = FakeMonotonicClock();
      final firstContainer = createContainer(
        quizzes: <String, StudyQuiz>{quiz.id: quiz},
        clock: firstClock,
        idGenerator: () => "persisted-session-id",
      );
      final recordedBeforeRestart = captureEvents(firstContainer.read(answerRecordedEventsProvider));

      final firstNotifier = firstContainer.read(studySessionProvider.notifier);
      await firstNotifier.start(quiz.id, StudyMode.quiz);
      firstClock.advance(const Duration(seconds: 10));
      firstNotifier.selectAnswer("q1-a1");
      firstNotifier.check();
      await pumpEventQueue();

      final savedSession = recordedBeforeRestart.single.snapshot;
      firstContainer.dispose();

      final secondClock = FakeMonotonicClock();
      final secondContainer = createContainer(quizzes: <String, StudyQuiz>{quiz.id: quiz}, clock: secondClock);
      final recordedAfterRestart = captureEvents(secondContainer.read(answerRecordedEventsProvider));

      final secondNotifier = secondContainer.read(studySessionProvider.notifier);
      await secondNotifier.restore(savedSession);

      final restoredState = secondContainer.read(studySessionProvider)!;
      expect(restoredState.sessionId, "persisted-session-id");
      expect(restoredState.currentQuestion?.id, "q2");
      expect(restoredState.totalStudyTime, const Duration(seconds: 10));
      expect(restoredState.progress.answeredCount, 1);
      expect(restoredState.progress.incorrectCount, 1);
      expect(restoredState.progress.remainingQuestions, 3);

      secondClock.advance(const Duration(seconds: 6));
      secondNotifier.selectAnswer("q2-a0");
      secondNotifier.check();
      secondNotifier.next();
      await pumpEventQueue();

      expect(recordedAfterRestart, hasLength(1));
      expect(recordedAfterRestart.single.sessionId, "persisted-session-id");
      expect(recordedAfterRestart.single.questionId, "q2");
      expect(recordedAfterRestart.single.elapsedSeconds, 6);
      expect(recordedAfterRestart.single.nextQuestion, "q3");
      expect(secondContainer.read(studySessionProvider)!.totalStudyTime, const Duration(seconds: 16));
      expect(secondContainer.read(studySessionProvider)!.currentQuestion?.id, "q3");
    });

    test("discard during async quiz loading prevents stale start from activating", () async {
      final completer = Completer<StudyQuiz?>();
      final quiz = buildStudyQuiz();
      final container = ProviderContainer.test(
        overrides: [studyQuizLoaderProvider.overrideWithValue((_) => completer.future)],
      );

      final notifier = container.read(studySessionProvider.notifier);
      final starting = notifier.start(quiz.id, StudyMode.quiz);
      notifier.discard();
      completer.complete(quiz);
      await starting;

      expect(container.read(studySessionProvider), isNull);
    });
  });
}
