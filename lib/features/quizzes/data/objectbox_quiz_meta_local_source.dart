import "../../../core/database/entities/quiz_entity.dart";
import "../../../core/database/objectbox_store.dart";
import "../../../objectbox.g.dart";
import "models/local_quiz_models.dart";
import "quiz_meta_local_source.dart";

final class ObjectBoxQuizMetaLocalSource implements QuizMetaLocalSource {
  final ObjectBoxStore _store;

  ObjectBoxQuizMetaLocalSource(this._store);

  QuizEntity? _findByServerId(String serverId) {
    final query = _store.quizzes.query(QuizEntity_.serverId.equals(serverId)).build();
    try {
      return query.findFirst();
    } finally {
      query.close();
    }
  }

  LocalQuizMeta _toDomain(QuizEntity entity) {
    return LocalQuizMeta(
      serverId: entity.serverId,
      title: entity.title,
      description: entity.description,
      creatorName: entity.creatorName,
      folderLocalId: entity.folderLocalId,
      version: entity.version,
      downloadedVersion: entity.downloadedVersion,
      isDownloaded: entity.isDownloaded,
      archivedAt: entity.archivedAt,
      deletedAt: entity.deletedAt,
      lastUsedAt: entity.lastUsedAt,
      canEdit: entity.canEdit,
      isAnonymous: entity.isAnonymous,
      questionCount: entity.questionCount,
      averageRating: entity.averageRating,
      reviewCount: entity.reviewCount,
      userRating: entity.userRating,
      downloadedAt: entity.downloadedAt,
      lastStudiedAt: entity.lastStudiedAt,
      updatedAt: entity.updatedAt,
      lastSyncedAt: entity.lastSyncedAt,
    );
  }

  void _upsertSingle(LocalQuizMeta meta) {
    final existing = _findByServerId(meta.serverId);
    if (existing == null) {
      // Download state is owned by QuizzesLocalSource.upsert, so it is never taken from meta.
      _store.quizzes.put(
        QuizEntity(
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
          questionCount: meta.questionCount,
          averageRating: meta.averageRating,
          reviewCount: meta.reviewCount,
          userRating: meta.userRating,
          lastStudiedAt: meta.lastStudiedAt,
          updatedAt: meta.updatedAt,
          lastSyncedAt: meta.lastSyncedAt,
        ),
      );
      return;
    }

    existing
      ..title = meta.title
      ..description = meta.description
      ..creatorName = meta.creatorName
      ..folderLocalId = meta.folderLocalId
      ..version = meta.version
      ..archivedAt = meta.archivedAt
      ..deletedAt = meta.deletedAt
      ..lastUsedAt = meta.lastUsedAt
      ..canEdit = meta.canEdit
      ..isAnonymous = meta.isAnonymous
      ..questionCount = meta.questionCount ?? existing.questionCount
      ..averageRating = meta.averageRating
      ..reviewCount = meta.reviewCount
      ..userRating = meta.userRating
      ..lastStudiedAt = meta.lastStudiedAt ?? existing.lastStudiedAt
      ..updatedAt = meta.updatedAt
      ..lastSyncedAt = meta.lastSyncedAt;

    _store.quizzes.put(existing);
  }

  void _deleteSingle(String serverId) {
    final existing = _findByServerId(serverId);
    if (existing == null) return;

    final questionIds = <int>[];
    final answerIds = <int>[];
    for (final question in existing.questions) {
      questionIds.add(question.id);
      for (final answer in question.answers) {
        answerIds.add(answer.id);
      }
    }

    if (answerIds.isNotEmpty) _store.answers.removeMany(answerIds);
    if (questionIds.isNotEmpty) _store.questions.removeMany(questionIds);
    _store.quizzes.remove(existing.id);
  }

  @override
  Future<void> delete(String serverId) async {
    _store.store.runInTransaction(TxMode.write, () {
      _deleteSingle(serverId);
    });
  }

  @override
  Future<List<LocalQuizMeta>> readAll() async {
    return _store.quizzes.getAll().map(_toDomain).toList();
  }

  @override
  Future<LocalQuizMeta?> readByServerId(String serverId) async {
    final entity = _findByServerId(serverId);
    if (entity == null) {
      return null;
    }
    return _toDomain(entity);
  }

  @override
  Future<void> upsert(LocalQuizMeta meta) async {
    _store.store.runInTransaction(TxMode.write, () => _upsertSingle(meta));
  }

  @override
  Future<void> upsertAll(List<LocalQuizMeta> items) async {
    _store.store.runInTransaction(TxMode.write, () {
      items.forEach(_upsertSingle);
    });
  }

  @override
  Future<void> syncAll(List<LocalQuizMeta> items) async {
    _store.store.runInTransaction(TxMode.write, () {
      final remoteIds = items.map((i) => i.serverId).toSet();
      final quizzes = _store.quizzes.getAll();

      for (final quiz in quizzes) {
        if (!remoteIds.contains(quiz.serverId)) {
          _deleteSingle(quiz.serverId);
        }
      }
      items.forEach(_upsertSingle);
    });
  }

  @override
  Stream<List<LocalQuizMeta>> watchAll() {
    return _store.quizzes.query().watch(triggerImmediately: true).map((query) => query.find().map(_toDomain).toList());
  }
}
