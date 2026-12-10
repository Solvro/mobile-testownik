import "models/local_quiz_models.dart";

abstract interface class QuizMetaLocalSource {
  Future<List<LocalQuizMeta>> readAll();

  Future<LocalQuizMeta?> readByServerId(String serverId);

  Stream<List<LocalQuizMeta>> watchAll();

  /// Updates metadata without overwriting already downloaded quiz content.
  Future<void> upsert(LocalQuizMeta meta);

  Future<void> upsertAll(List<LocalQuizMeta> items);

  Future<void> delete(String serverId);
}
