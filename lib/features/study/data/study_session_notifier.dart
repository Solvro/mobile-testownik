import "package:hooks_riverpod/hooks_riverpod.dart";

import "../domain/quiz_engine.dart";
import "../domain/study_quiz.dart";
import "../domain/study_session_models.dart";
import "../domain/study_settings.dart";
import "study_session_providers.dart";

class StudySessionNotifier extends Notifier<StudySessionState?> {
  QuizEngine? _engine;
  String? _sessionId;
  StudyMode? _mode;
  var _baseStudyTime = Duration.zero;
  var _currentQuestionAccumulated = Duration.zero;
  Duration? _questionStartedAt;
  var _isTimerPaused = false;
  var _operationToken = 0;

  @override
  StudySessionState? build() {
    ref.onDispose(_clearInternal);
    return null;
  }

  Stream<StudySessionEvent> get events => ref.read(studySessionEventsProvider);

  bool get isTimerPaused => _isTimerPaused;

  Duration get currentQuestionElapsed {
    final startedAt = _questionStartedAt;
    final running = startedAt == null ? Duration.zero : _nonNegative(ref.read(studyClockProvider).elapsed - startedAt);
    return _currentQuestionAccumulated + running;
  }

  Duration get currentTotalStudyTime => _baseStudyTime + currentQuestionElapsed;

  SavedStudySession? get currentSnapshot => _snapshotAt(currentTotalStudyTime);

  Future<void> start(String quizId, StudyMode mode, {String? sessionId, int? seed}) async {
    if (sessionId != null && sessionId.isEmpty) {
      throw ArgumentError.value(sessionId, "sessionId", "Session id cannot be empty.");
    }
    _resetSession();
    final token = _operationToken;
    final quiz = await _loadQuiz(quizId, token);
    if (quiz == null) {
      return;
    }

    final settings = ref.read(studySettingsProvider);
    final engine = QuizEngine(quiz: quiz, settings: settings, seed: seed);
    final resolvedSessionId = sessionId ?? ref.read(studySessionIdGeneratorProvider)();
    _activateSession(engine: engine, sessionId: resolvedSessionId, mode: mode, studyTime: Duration.zero);

    final snapshot = _snapshotAt(_baseStudyTime);
    if (snapshot != null) {
      ref
          .read(studySessionEventBusProvider)
          .emit(StudySessionStarted(sessionId: resolvedSessionId, quizId: quiz.id, mode: mode, snapshot: snapshot));
    }
  }

  Future<void> restore(SavedStudySession savedSession, {int? seed}) async {
    _resetSession();
    final token = _operationToken;
    final quiz = await _loadQuiz(savedSession.quizId, token);
    if (quiz == null) {
      return;
    }

    final settings = ref.read(studySettingsProvider);
    final engine = QuizEngine.restore(
      quiz: quiz,
      snapshot: savedSession.engineSnapshot,
      settings: settings,
      seed: seed,
    );
    _activateSession(
      engine: engine,
      sessionId: savedSession.sessionId,
      mode: savedSession.mode,
      studyTime: _nonNegative(savedSession.studyTime),
    );
  }

  void selectAnswer(String answerId) {
    final current = state;
    final question = current?.currentQuestion;
    if (current == null || question == null || current.mode != StudyMode.quiz || current.isAnswerChecked) {
      return;
    }
    if (!question.answers.any((answer) => answer.id == answerId)) {
      throw ArgumentError.value(answerId, "answerId", "Answer does not belong to the current question.");
    }

    final List<String> updatedSelection;
    if (question.isMultipleChoice) {
      updatedSelection = current.selectedAnswerIds.contains(answerId)
          ? <String>[
              for (final id in current.selectedAnswerIds)
                if (id != answerId) id,
            ]
          : <String>[...current.selectedAnswerIds, answerId];
    } else {
      updatedSelection = <String>[answerId];
    }

    state = _buildState(
      currentQuestion: question,
      selectedAnswerIds: updatedSelection,
      lastCheckResult: null,
      lastQuestionElapsed: current.lastQuestionElapsed,
    );
  }

  AnswerCheckResult? check() {
    final current = state;
    final engine = _engine;
    final question = current?.currentQuestion;
    if (current == null || engine == null || question == null || !current.canCheck) {
      return null;
    }

    final elapsed = _takeElapsed(restartTimer: false);
    final result = engine.check(question.id, current.selectedAnswerIds);
    state = _buildState(
      currentQuestion: question,
      selectedAnswerIds: result.selectedAnswerIds,
      lastCheckResult: result,
      lastQuestionElapsed: elapsed,
    );
    _emitAnswerRecorded(result: result, elapsed: elapsed, mode: StudyMode.quiz);
    return result;
  }

  void next() {
    final current = state;
    final engine = _engine;
    if (current == null || engine == null || !current.canAdvance) {
      return;
    }

    final nextQuestion = engine.nextQuestion();
    _currentQuestionAccumulated = Duration.zero;
    _questionStartedAt = nextQuestion == null || _isTimerPaused ? null : ref.read(studyClockProvider).elapsed;
    state = _buildState(
      currentQuestion: nextQuestion,
      selectedAnswerIds: const <String>[],
      lastCheckResult: null,
      lastQuestionElapsed: null,
    );
  }

  AnswerCheckResult? skip() {
    final current = state;
    final engine = _engine;
    final question = current?.currentQuestion;
    if (current == null || engine == null || question == null || !current.canSkip) {
      return null;
    }

    final result = engine.recordOutcome(question.id, isCorrect: false);
    final nextQuestion = engine.nextQuestion();
    final elapsed = _takeElapsed(restartTimer: nextQuestion != null);
    state = _buildState(
      currentQuestion: nextQuestion,
      selectedAnswerIds: const <String>[],
      lastCheckResult: null,
      lastQuestionElapsed: elapsed,
    );
    _emitAnswerRecorded(result: result, elapsed: elapsed, mode: StudyMode.quiz, isSkipped: true);
    return result;
  }

  void switchMode(StudyMode mode) {
    final current = state;
    final engine = _engine;
    if (current == null || engine == null || current.mode == mode) {
      return;
    }

    _mode = mode;
    final StudyQuestion? activeQuestion;
    if (current.isAnswerChecked) {
      activeQuestion = engine.nextQuestion();
      _currentQuestionAccumulated = Duration.zero;
      _questionStartedAt = activeQuestion == null || _isTimerPaused ? null : ref.read(studyClockProvider).elapsed;
    } else {
      activeQuestion = current.currentQuestion;
    }

    state = _buildState(
      currentQuestion: activeQuestion,
      selectedAnswerIds: const <String>[],
      lastCheckResult: null,
      lastQuestionElapsed: null,
    );
  }

  void pauseTimer() {
    if (_engine == null || _isTimerPaused) {
      return;
    }
    _isTimerPaused = true;
    final startedAt = _questionStartedAt;
    if (startedAt != null) {
      _currentQuestionAccumulated += _nonNegative(ref.read(studyClockProvider).elapsed - startedAt);
      _questionStartedAt = null;
    }
  }

  void resumeTimer() {
    if (_engine == null || !_isTimerPaused) {
      return;
    }
    _isTimerPaused = false;
    final current = state;
    if (current != null && !current.isFinished && !current.isAnswerChecked) {
      _questionStartedAt = ref.read(studyClockProvider).elapsed;
    }
  }

  void markKnown() => _recordFlashcard(isKnown: true);

  void markNotYet() => _recordFlashcard(isKnown: false);

  void end() => _finishWith((sessionId, quizId) => StudySessionEnded(sessionId: sessionId, quizId: quizId));

  void discard() => _finishWith((sessionId, quizId) => StudySessionDiscarded(sessionId: sessionId, quizId: quizId));

  void _recordFlashcard({required bool isKnown}) {
    final current = state;
    final engine = _engine;
    final question = current?.currentQuestion;
    if (current == null || engine == null || question == null || current.mode != StudyMode.flashcards) {
      return;
    }

    final result = engine.recordOutcome(question.id, isCorrect: isKnown);
    final nextQuestion = engine.nextQuestion();
    final elapsed = _takeElapsed(restartTimer: nextQuestion != null);
    state = _buildState(
      currentQuestion: nextQuestion,
      selectedAnswerIds: const <String>[],
      lastCheckResult: null,
      lastQuestionElapsed: elapsed,
    );
    _emitAnswerRecorded(result: result, elapsed: elapsed, mode: StudyMode.flashcards);
  }

  void _finishWith(StudySessionEvent Function(String sessionId, String quizId) createEvent) {
    final sessionId = _sessionId;
    final quizId = _engine?.quiz.id;
    _resetSession();
    if (sessionId != null && quizId != null) {
      ref.read(studySessionEventBusProvider).emit(createEvent(sessionId, quizId));
    }
  }

  Future<StudyQuiz?> _loadQuiz(String quizId, int token) async {
    final quiz = await ref.read(studyQuizLoaderProvider)(quizId);
    if (token != _operationToken) {
      return null;
    }
    if (quiz == null) {
      throw StudyQuizNotFoundException(quizId);
    }
    return quiz;
  }

  void _activateSession({
    required QuizEngine engine,
    required String sessionId,
    required StudyMode mode,
    required Duration studyTime,
  }) {
    _engine = engine;
    _sessionId = sessionId;
    _mode = mode;
    _baseStudyTime = studyTime;
    _currentQuestionAccumulated = Duration.zero;
    _isTimerPaused = false;
    _questionStartedAt = engine.currentQuestion == null ? null : ref.read(studyClockProvider).elapsed;
    state = _buildState(
      currentQuestion: engine.currentQuestion,
      selectedAnswerIds: const <String>[],
      lastCheckResult: null,
      lastQuestionElapsed: null,
    );
  }

  void _emitAnswerRecorded({
    required AnswerCheckResult result,
    required Duration elapsed,
    required StudyMode mode,
    bool isSkipped = false,
  }) {
    final engine = _engine;
    final sessionId = _sessionId;
    final snapshot = _snapshotAt(_baseStudyTime);
    if (engine == null || sessionId == null || snapshot == null) {
      return;
    }

    ref
        .read(studySessionEventBusProvider)
        .emit(
          AnswerRecorded(
            sessionId: sessionId,
            quizId: engine.quiz.id,
            quizVersion: engine.quiz.version,
            mode: mode,
            questionId: result.questionId,
            selectedAnswers: result.selectedAnswerIds,
            isCorrect: result.isCorrect,
            isSkipped: isSkipped,
            elapsedSeconds: elapsed.inSeconds,
            nextQuestion: result.nextQuestionId,
            snapshot: snapshot,
          ),
        );
  }

  Duration _takeElapsed({required bool restartTimer}) {
    final now = ref.read(studyClockProvider).elapsed;
    final startedAt = _questionStartedAt;
    final running = startedAt == null ? Duration.zero : _nonNegative(now - startedAt);
    final elapsed = _currentQuestionAccumulated + running;
    _baseStudyTime += elapsed;
    _currentQuestionAccumulated = Duration.zero;
    _questionStartedAt = restartTimer && !_isTimerPaused ? now : null;
    return elapsed;
  }

  StudySessionState _buildState({
    required StudyQuestion? currentQuestion,
    required List<String> selectedAnswerIds,
    required AnswerCheckResult? lastCheckResult,
    required Duration? lastQuestionElapsed,
  }) {
    final engine = _engine!;
    return StudySessionState(
      sessionId: _sessionId!,
      quizId: engine.quiz.id,
      quizTitle: engine.quiz.title,
      quizVersion: engine.quiz.version,
      mode: _mode!,
      currentQuestion: currentQuestion,
      selectedAnswerIds: selectedAnswerIds,
      lastCheckResult: lastCheckResult,
      progress: engine.progress,
      totalStudyTime: _baseStudyTime,
      lastQuestionElapsed: lastQuestionElapsed,
    );
  }

  SavedStudySession? _snapshotAt(Duration studyTime) {
    final engine = _engine;
    final sessionId = _sessionId;
    final mode = _mode;
    if (engine == null || sessionId == null || mode == null) {
      return null;
    }
    return SavedStudySession(
      sessionId: sessionId,
      quizId: engine.quiz.id,
      mode: mode,
      studyTime: studyTime,
      engineSnapshot: engine.snapshot(),
    );
  }

  void _resetSession() {
    _clearInternal();
    state = null;
  }

  void _clearInternal() {
    _operationToken++;
    _engine = null;
    _sessionId = null;
    _mode = null;
    _baseStudyTime = Duration.zero;
    _currentQuestionAccumulated = Duration.zero;
    _questionStartedAt = null;
    _isTimerPaused = false;
  }

  static Duration _nonNegative(Duration duration) => duration.isNegative ? Duration.zero : duration;
}
