import "quiz.dart";

abstract interface class QuizzesRepository {
  Stream<List<Quiz>> watchQuizzesInFolder(String folderId);
  Stream<List<Quiz>> watchQuizzesWithoutFolder();
  Stream<List<Quiz>> watchRecent({int limit = 5});
  Future<void> refresh();
}
