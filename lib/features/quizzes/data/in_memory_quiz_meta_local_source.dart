import "in_memory_quiz_store.dart";
import "models/local_quiz_models.dart";
import "quiz_meta_local_source.dart";

final class InMemoryQuizMetaLocalSource implements QuizMetaLocalSource {
  final InMemoryQuizStore _store;

  InMemoryQuizMetaLocalSource(this._store);

  List<LocalQuizMeta> _snapshot() => List.unmodifiable(_store.quizzes.map((quiz) => quiz.meta));

  /// Takes metadata from [meta], but keeps the download state and content already stored.
  LocalQuiz _merge(LocalQuizMeta meta) {
    final existing = _store.find(meta.serverId);
    return LocalQuiz(
      meta: LocalQuizMeta(
        serverId: meta.serverId,
        title: meta.title,
        description: meta.description,
        creatorName: meta.creatorName,
        folderLocalId: meta.folderLocalId,
        version: meta.version,
        archivedAt: meta.archivedAt,
        deletedAt: meta.deletedAt,
        lastUsedAt: meta.lastUsedAt,
        canEdit: meta.canEdit,
        isAnonymous: meta.isAnonymous,
        questionCount: meta.questionCount ?? existing?.meta.questionCount,
        averageRating: meta.averageRating,
        reviewCount: meta.reviewCount,
        userRating: meta.userRating,
        updatedAt: meta.updatedAt,
        lastSyncedAt: meta.lastSyncedAt,
        lastStudiedAt: meta.lastStudiedAt ?? existing?.meta.lastStudiedAt,
        isDownloaded: existing?.meta.isDownloaded ?? false,
        downloadedVersion: existing?.meta.downloadedVersion,
        downloadedAt: existing?.meta.downloadedAt,
      ),
      questions: existing?.questions ?? const [],
    );
  }

  @override
  Future<void> delete(String serverId) async => _store.remove(serverId);

  @override
  Future<List<LocalQuizMeta>> readAll() async => _snapshot();

  @override
  Future<LocalQuizMeta?> readByServerId(String serverId) async => _store.find(serverId)?.meta;

  @override
  Future<void> upsert(LocalQuizMeta meta) => upsertAll([meta]);

  @override
  Future<void> syncAll(List<LocalQuizMeta> items) async => _store.replaceAll(items.map(_merge));

  @override
  Future<void> upsertAll(List<LocalQuizMeta> items) async => _store.putAll(items.map(_merge));

  @override
  Stream<List<LocalQuizMeta>> watchAll() => _store.watch(_snapshot);
}
