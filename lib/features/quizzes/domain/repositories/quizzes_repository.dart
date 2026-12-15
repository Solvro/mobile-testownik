import "../entities/quiz.dart";
import "../entities/quiz_folder.dart";

abstract interface class QuizzesRepository {
  /// Emits metadata only; load a quiz's full content on demand when it is opened.
  ///
  /// Implementations own local/remote reconciliation and may emit local changes
  /// or network refreshes through these streams. Refresh from the server on the
  /// first connection and expose its outcome as feature-level state/notices.
  /// Preserve temporary offline IDs, deletion markers, account isolation, and
  /// server truth during refresh; validate folder moves against cycles.
  Stream<List<Quiz>> watchQuizzes();

  Stream<List<QuizFolder>> watchFolders();

  /// Load only the requested folder's quiz metadata, never the whole library.
  Stream<List<Quiz>> watchFolderQuizzes(String folderId);
}
