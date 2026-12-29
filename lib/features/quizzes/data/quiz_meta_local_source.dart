import "models/local_quiz_models.dart";

abstract interface class QuizMetaLocalSource {
  Future<List<LocalQuizMeta>> readAll();

  Future<LocalQuizMeta?> readByServerId(String serverId);

  Stream<List<LocalQuizMeta>> watchAll();

  /// Updates metadata without overwriting already downloaded quiz content.
  Future<void> upsert(LocalQuizMeta meta);

  Future<void> upsertAll(List<LocalQuizMeta> items);

  /// Makes local metadata match [items], the full list from the server.
  /// Quizzes missing from [items] are deleted with their content.
  /// Downloaded content of the remaining quizzes is kept.
  Future<void> syncAll(List<LocalQuizMeta> items);

  Future<void> delete(String serverId);
}
