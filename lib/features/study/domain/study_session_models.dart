import "dart:async";

import "package:freezed_annotation/freezed_annotation.dart" show DeepCollectionEquality, immutable;

import "quiz_engine.dart";
import "study_quiz.dart";
import "study_settings.dart";

const _collectionEquality = DeepCollectionEquality();

abstract interface class MonotonicClock {
  Duration get elapsed;
}

final class StopwatchMonotonicClock implements MonotonicClock {
  StopwatchMonotonicClock() : _stopwatch = Stopwatch()..start();

  final Stopwatch _stopwatch;

  @override
  Duration get elapsed => _stopwatch.elapsed;
}

@immutable
final class SavedStudySession {
  const SavedStudySession({
    required this.sessionId,
    required this.quizId,
    required this.mode,
    required this.studyTime,
    required this.engineSnapshot,
  });

  final String sessionId;
  final String quizId;
  final StudyMode mode;
  final Duration studyTime;
  final QuizEngineSnapshot engineSnapshot;

  @override
  bool operator ==(Object other) {
    return other is SavedStudySession &&
        other.sessionId == sessionId &&
        other.quizId == quizId &&
        other.mode == mode &&
        other.studyTime == studyTime &&
        other.engineSnapshot == engineSnapshot;
  }

  @override
  int get hashCode => Object.hash(sessionId, quizId, mode, studyTime, engineSnapshot);
}

@immutable
final class StudySessionState {
  StudySessionState({
    required this.sessionId,
    required this.quizId,
    required this.quizTitle,
    required this.quizVersion,
    required this.mode,
    required this.currentQuestion,
    required List<String> selectedAnswerIds,
    required this.lastCheckResult,
    required this.progress,
    required this.totalStudyTime,
    required this.lastQuestionElapsed,
  }) : selectedAnswerIds = List<String>.unmodifiable(selectedAnswerIds);

  final String sessionId;
  final String quizId;
  final String quizTitle;
  final int quizVersion;
  final StudyMode mode;
  final StudyQuestion? currentQuestion;
  final List<String> selectedAnswerIds;
  final AnswerCheckResult? lastCheckResult;
  final StudyProgress progress;
  final Duration totalStudyTime;
  final Duration? lastQuestionElapsed;

  bool get isAnswerChecked => lastCheckResult != null;

  bool get isFinished => currentQuestion == null;

  bool get canCheck {
    final question = currentQuestion;
    if (mode != StudyMode.quiz || question == null || isAnswerChecked) {
      return false;
    }
    return question.isMultipleChoice || selectedAnswerIds.isNotEmpty;
  }

  bool get canSkip => mode == StudyMode.quiz && !isFinished && !isAnswerChecked;

  bool get canAdvance => mode == StudyMode.quiz && isAnswerChecked;

  @override
  bool operator ==(Object other) {
    return other is StudySessionState &&
        other.sessionId == sessionId &&
        other.quizId == quizId &&
        other.quizTitle == quizTitle &&
        other.quizVersion == quizVersion &&
        other.mode == mode &&
        other.currentQuestion == currentQuestion &&
        _collectionEquality.equals(other.selectedAnswerIds, selectedAnswerIds) &&
        other.lastCheckResult == lastCheckResult &&
        other.progress == progress &&
        other.totalStudyTime == totalStudyTime &&
        other.lastQuestionElapsed == lastQuestionElapsed;
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    quizId,
    quizTitle,
    quizVersion,
    mode,
    currentQuestion,
    _collectionEquality.hash(selectedAnswerIds),
    lastCheckResult,
    progress,
    totalStudyTime,
    lastQuestionElapsed,
  );
}

@immutable
sealed class StudySessionEvent {
  const StudySessionEvent({required this.sessionId, required this.quizId});

  final String sessionId;
  final String quizId;
}

@immutable
final class StudySessionStarted extends StudySessionEvent {
  const StudySessionStarted({
    required super.sessionId,
    required super.quizId,
    required this.mode,
    required this.snapshot,
  });

  final StudyMode mode;
  final SavedStudySession snapshot;

  @override
  bool operator ==(Object other) {
    return other is StudySessionStarted &&
        other.sessionId == sessionId &&
        other.quizId == quizId &&
        other.mode == mode &&
        other.snapshot == snapshot;
  }

  @override
  int get hashCode => Object.hash(sessionId, quizId, mode, snapshot);
}

@immutable
final class AnswerRecorded extends StudySessionEvent {
  AnswerRecorded({
    required super.sessionId,
    required super.quizId,
    required this.quizVersion,
    required this.mode,
    required this.questionId,
    required List<String> selectedAnswers,
    required this.isCorrect,
    this.isSkipped = false,
    required this.elapsedSeconds,
    required this.nextQuestion,
    required this.snapshot,
  }) : selectedAnswers = List<String>.unmodifiable(selectedAnswers);

  final int quizVersion;
  final StudyMode mode;
  final String questionId;
  final List<String> selectedAnswers;
  final bool isCorrect;
  final bool isSkipped;
  final int elapsedSeconds;
  final String? nextQuestion;
  final SavedStudySession snapshot;

  @override
  bool operator ==(Object other) {
    return other is AnswerRecorded &&
        other.sessionId == sessionId &&
        other.quizId == quizId &&
        other.quizVersion == quizVersion &&
        other.mode == mode &&
        other.questionId == questionId &&
        _collectionEquality.equals(other.selectedAnswers, selectedAnswers) &&
        other.isCorrect == isCorrect &&
        other.isSkipped == isSkipped &&
        other.elapsedSeconds == elapsedSeconds &&
        other.nextQuestion == nextQuestion &&
        other.snapshot == snapshot;
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    quizId,
    quizVersion,
    mode,
    questionId,
    _collectionEquality.hash(selectedAnswers),
    isCorrect,
    isSkipped,
    elapsedSeconds,
    nextQuestion,
    snapshot,
  );
}

@immutable
final class StudySessionEnded extends StudySessionEvent {
  const StudySessionEnded({required super.sessionId, required super.quizId});

  @override
  bool operator ==(Object other) =>
      other is StudySessionEnded && other.sessionId == sessionId && other.quizId == quizId;

  @override
  int get hashCode => Object.hash(sessionId, quizId);
}

@immutable
final class StudySessionDiscarded extends StudySessionEvent {
  const StudySessionDiscarded({required super.sessionId, required super.quizId});

  @override
  bool operator ==(Object other) =>
      other is StudySessionDiscarded && other.sessionId == sessionId && other.quizId == quizId;

  @override
  int get hashCode => Object.hash(sessionId, quizId);
}

final class StudySessionEventBus {
  final _controller = StreamController<StudySessionEvent>.broadcast();

  Stream<StudySessionEvent> get stream => _controller.stream;

  Stream<AnswerRecorded> get answerRecorded =>
      _controller.stream.where((event) => event is AnswerRecorded).cast<AnswerRecorded>();

  void emit(StudySessionEvent event) {
    if (!_controller.isClosed) {
      _controller.add(event);
    }
  }

  void dispose() {
    unawaited(_controller.close());
  }
}
