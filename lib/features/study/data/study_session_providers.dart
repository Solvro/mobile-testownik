import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:uuid/uuid.dart";

import "../../quizzes/data/models/local_quiz_models.dart";
import "../../quizzes/data/quizzes_local_source_providers.dart";
import "../domain/study_quiz.dart";
import "../domain/study_session_models.dart";
import "../domain/study_settings.dart";
import "study_session_notifier.dart";

typedef StudyQuizLoader = Future<StudyQuiz?> Function(String quizId);
typedef SessionIdGenerator = String Function();

StudyQuiz studyQuizFromLocal(LocalQuiz quiz) {
  return StudyQuiz(
    id: quiz.meta.serverId,
    title: quiz.meta.title,
    version: quiz.meta.downloadedVersion ?? quiz.meta.version,
    questions: <StudyQuestion>[for (final question in quiz.questions) _questionFromLocal(question)],
  );
}

StudyQuestion _questionFromLocal(LocalQuestion question) {
  return StudyQuestion(
    id: question.serverId,
    text: question.text,
    answers: <StudyAnswer>[
      for (final answer in question.answers)
        StudyAnswer(
          id: answer.serverId,
          text: answer.text,
          isCorrect: answer.isCorrect,
          imageUrl: answer.imageUrl,
          localImagePath: answer.localImagePath,
        ),
    ],
    type: _questionTypeFromLocal(question),
    openMatching: _openMatchingFromLocal(question.openMatching),
    explanation: question.explanation,
    imageUrl: question.imageUrl,
    localImagePath: question.localImagePath,
    isMarkdownEnabled: question.isMarkdownEnabled,
  );
}

StudyQuestionType _questionTypeFromLocal(LocalQuestion question) {
  return switch (question.type.toLowerCase()) {
    "single_choice" || "single" => StudyQuestionType.singleChoice,
    "multiple_choice" || "multiple" => StudyQuestionType.multipleChoice,
    "true_false" => StudyQuestionType.trueFalse,
    "open" => StudyQuestionType.open,
    _ =>
      question.answers.where((answer) => answer.isCorrect).length > 1
          ? StudyQuestionType.multipleChoice
          : StudyQuestionType.singleChoice,
  };
}

StudyOpenMatching? _openMatchingFromLocal(String? value) {
  return switch (value?.toLowerCase()) {
    "exact" => StudyOpenMatching.exact,
    "similar" => StudyOpenMatching.similar,
    _ => null,
  };
}

final studySettingsProvider = Provider<StudySettings>((ref) => StudySettings.defaults);

final studyClockProvider = Provider<MonotonicClock>((ref) => StopwatchMonotonicClock());

final studySessionIdGeneratorProvider = Provider<SessionIdGenerator>((ref) {
  const uuid = Uuid();
  return uuid.v4;
});

final studyQuizLoaderProvider = Provider<StudyQuizLoader>((ref) {
  return (quizId) async {
    final localQuiz = await ref.read(quizzesLocalSourceProvider).readByServerId(quizId);
    return localQuiz == null ? null : studyQuizFromLocal(localQuiz);
  };
});

final studySessionEventBusProvider = Provider<StudySessionEventBus>((ref) {
  final bus = StudySessionEventBus();
  ref.onDispose(bus.dispose);
  return bus;
});

final studySessionEventsProvider = Provider<Stream<StudySessionEvent>>((ref) {
  return ref.watch(studySessionEventBusProvider).stream;
});

final answerRecordedEventsProvider = Provider<Stream<AnswerRecorded>>((ref) {
  return ref.watch(studySessionEventBusProvider).answerRecorded;
});

final studySessionProvider = NotifierProvider<StudySessionNotifier, StudySessionState?>(StudySessionNotifier.new);
