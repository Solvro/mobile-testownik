import "../domain/quiz.dart";
import "../domain/quizzes_repository.dart";
import "models/local_quiz_models.dart";
import "quiz_meta_local_source.dart";
import "quizzes_remote_source.dart";

final class CachedQuizzesRepository implements QuizzesRepository {
  final QuizMetaLocalSource _quizMetaLocalSource;
  final QuizzesRemoteSource _quizzesRemoteSource;

  CachedQuizzesRepository(this._quizMetaLocalSource, this._quizzesRemoteSource);

  @override
  Future<void> refresh() async {
    final items = await _quizzesRemoteSource.fetchAll();
    final existingItems = items.where((q) => q.deletedAt == null).toList();
    await _quizMetaLocalSource.syncAll(existingItems);
  }

  @override
  Stream<List<Quiz>> watchQuizzesInFolder(String folderId) {
    return _quizMetaLocalSource.watchAll().map(
      (quizzes) => quizzes.where((q) => q.folderLocalId == folderId).map(_toQuiz).toList(),
    );
  }

  @override
  Stream<List<Quiz>> watchQuizzesWithoutFolder() {
    return _quizMetaLocalSource.watchAll().map(
      (quizzes) => quizzes.where((q) => q.folderLocalId == null).map(_toQuiz).toList(),
    );
  }

  @override
  Stream<List<Quiz>> watchRecent({int limit = 5}) {
    return _quizMetaLocalSource.watchAll().map((quizzes) => _selectRecent(quizzes, limit));
  }

  List<Quiz> _selectRecent(List<LocalQuizMeta> items, int limit) {
    final used = items.where((quiz) => _latestUsedAt(quiz) != null).toList();
    used.sort((a, b) => _latestUsedAt(b)!.compareTo(_latestUsedAt(a)!));

    return used.take(limit).map(_toQuiz).toList();
  }

  Quiz _toQuiz(LocalQuizMeta quizMeta) {
    return Quiz(
      id: quizMeta.serverId,
      title: quizMeta.title,
      questionCount: quizMeta.questionCount,
      lastUsedAt: _latestUsedAt(quizMeta),
      isOutdated: quizMeta.isDownloaded && quizMeta.downloadedVersion != quizMeta.version,
    );
  }

  DateTime? _latestUsedAt(LocalQuizMeta quizMeta) {
    final lastUsedAt = quizMeta.lastUsedAt;
    final lastStudiedAt = quizMeta.lastStudiedAt;

    if (lastUsedAt == null) return lastStudiedAt;
    if (lastStudiedAt == null) return lastUsedAt;
    if (lastUsedAt.isAfter(lastStudiedAt)) return lastUsedAt;
    return lastStudiedAt;
  }
}
