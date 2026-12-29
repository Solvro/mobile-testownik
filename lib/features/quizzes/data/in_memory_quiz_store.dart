import "dart:async";

import "models/local_quiz_models.dart";
import "src/watch_changes.dart";

/// State shared by `InMemoryQuizMetaLocalSource` and `InMemoryQuizzesLocalSource`,
/// just like both ObjectBox sources share `QuizEntity`.
final class InMemoryQuizStore {
  final _changes = StreamController<void>.broadcast();
  Map<String, LocalQuiz> _quizzes = {};

  LocalStudySession? studySession;

  Iterable<LocalQuiz> get quizzes => _quizzes.values;

  LocalQuiz? find(String serverId) => _quizzes[serverId];

  void putAll(Iterable<LocalQuiz> quizzes) {
    // Work on a copy, so a failed write leaves the previous state untouched.
    final updated = {..._quizzes, for (final quiz in quizzes) quiz.meta.serverId: quiz};
    _checkUniqueContentIds(updated.values);
    _quizzes = updated;
    _changes.add(null);
  }

  /// Replaces all stored quizzes with [quizzes] and notifies listeners once.
  void replaceAll(Iterable<LocalQuiz> quizzes) {
    final updated = {for (final quiz in quizzes) quiz.meta.serverId: quiz};
    _checkUniqueContentIds(updated.values);
    _quizzes = updated;
    _changes.add(null);
  }

  void remove(String serverId) {
    if (_quizzes.remove(serverId) != null) _changes.add(null);
  }

  Stream<T> watch<T>(T Function() read) => watchChanges(_changes.stream, read);

  Future<void> dispose() => _changes.close();

  /// Mirrors the unique `serverId` constraints of `QuestionEntity` and `AnswerEntity`.
  static void _checkUniqueContentIds(Iterable<LocalQuiz> quizzes) {
    final questionIds = <String>{};
    final answerIds = <String>{};
    for (final question in quizzes.expand((quiz) => quiz.questions)) {
      if (!questionIds.add(question.serverId)) {
        throw StateError("Duplicate question serverId: ${question.serverId}");
      }
      for (final answer in question.answers) {
        if (!answerIds.add(answer.serverId)) {
          throw StateError("Duplicate answer serverId: ${answer.serverId}");
        }
      }
    }
  }
}
