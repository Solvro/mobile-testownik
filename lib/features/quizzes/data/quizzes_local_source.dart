import "models/local_quiz_models.dart";

abstract interface class QuizzesLocalSource {
  Future<LocalQuiz?> readByServerId(String serverId);

  Stream<LocalQuiz?> watchByServerId(String serverId);

  /// Atomically writes quiz metadata together with all its questions and answers.
  Future<void> upsert(LocalQuiz quiz);

  /// Atomically removes the quiz together with all its questions and answers.
  Future<void> delete(String serverId);

  /// Explicit local-only check whether a quiz is downloaded and ready offline.
  Future<bool> isDownloaded(String serverId);

  /// Slot for the current local study session (to be filled in by A10).
  Future<LocalStudySession?> readStudySession();

  Future<void> saveStudySession(LocalStudySession session);

  Future<void> clearStudySession();
}
