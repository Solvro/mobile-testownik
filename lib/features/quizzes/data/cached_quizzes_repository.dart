import "../domain/quiz.dart";
import "../domain/quizzes_repository.dart";
import "quiz_meta_local_source.dart";
import "quizzes_remote_source.dart";

final class CachedQuizzesRepository implements QuizzesRepository {
  final QuizMetaLocalSource _quizMetaLocalSource;
  final QuizzesRemoteSource _quizzesRemoteSource;

  CachedQuizzesRepository(this._quizMetaLocalSource, this._quizzesRemoteSource);

  @override
  Future<void> refresh() async {
    final items = await _quizzesRemoteSource.fetchAll();
    await _quizMetaLocalSource.syncAll(items);
  }

  @override
  Stream<List<Quiz>> watchQuizzesInFolder(String folderId) {
    throw UnimplementedError();
  }

  @override
  Stream<List<Quiz>> watchQuizzesWithoutFolder() {
    throw UnimplementedError();
  }

  @override
  Stream<List<Quiz>> watchRecent({int limit = 5}) {
    throw UnimplementedError();
  }
}
