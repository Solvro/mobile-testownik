import "in_memory_quiz_store.dart";
import "models/local_quiz_models.dart";
import "quizzes_local_source.dart";

final class InMemoryQuizzesLocalSource implements QuizzesLocalSource {
  final InMemoryQuizStore _store;

  InMemoryQuizzesLocalSource(this._store);

  LocalQuiz? _readDownloaded(String serverId) {
    final quiz = _store.find(serverId);
    return quiz != null && quiz.meta.isDownloaded ? quiz : null;
  }

  static LocalQuizMeta _downloadedMeta(LocalQuizMeta meta, LocalQuizMeta? existing) {
    return LocalQuizMeta(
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
      updatedAt: meta.updatedAt,
      lastSyncedAt: meta.lastSyncedAt,
      lastStudiedAt: meta.lastStudiedAt ?? existing?.lastStudiedAt,
      isDownloaded: true,
      downloadedVersion: meta.version,
      downloadedAt: meta.downloadedAt ?? DateTime.now(),
    );
  }

  static LocalQuestion _withSortedAnswers(LocalQuestion question) {
    final answers = question.answers.toList();
    answers.sort((a, b) => a.order.compareTo(b.order));
    return LocalQuestion(
      serverId: question.serverId,
      order: question.order,
      text: question.text,
      imageUrl: question.imageUrl,
      localImagePath: question.localImagePath,
      explanation: question.explanation,
      type: question.type,
      openMatching: question.openMatching,
      isMarkdownEnabled: question.isMarkdownEnabled,
      answers: List.unmodifiable(answers),
    );
  }

  static List<LocalQuestion> _sortedQuestions(List<LocalQuestion> questions) {
    final sorted = questions.map(_withSortedAnswers).toList();
    sorted.sort((a, b) => a.order.compareTo(b.order));
    return List.unmodifiable(sorted);
  }

  @override
  Future<void> clearStudySession() async => _store.studySession = null;

  @override
  Future<void> delete(String serverId) async => _store.remove(serverId);

  @override
  Future<bool> isDownloaded(String serverId) async => _readDownloaded(serverId) != null;

  @override
  Future<LocalQuiz?> readByServerId(String serverId) async => _readDownloaded(serverId);

  @override
  Future<LocalStudySession?> readStudySession() async => _store.studySession;

  @override
  Future<void> saveStudySession(LocalStudySession session) async => _store.studySession = session;

  @override
  Future<void> upsert(LocalQuiz quiz) async {
    final existing = _store.find(quiz.meta.serverId);
    _store.putAll([
      LocalQuiz(meta: _downloadedMeta(quiz.meta, existing?.meta), questions: _sortedQuestions(quiz.questions)),
    ]);
  }

  @override
  Stream<LocalQuiz?> watchByServerId(String serverId) => _store.watch(() => _readDownloaded(serverId));
}
