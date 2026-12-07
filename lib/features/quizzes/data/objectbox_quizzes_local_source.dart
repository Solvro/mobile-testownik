import "../../../core/database/entities/answer_entity.dart";
import "../../../core/database/entities/question_entity.dart";
import "../../../core/database/entities/quiz_entity.dart";
import "../../../core/database/entities/study_session_entity.dart";
import "../../../core/database/objectbox_store.dart";
import "../../../objectbox.g.dart";
import "models/local_quiz_models.dart";
import "quizzes_local_source.dart";

final class ObjectBoxQuizzesLocalSource implements QuizzesLocalSource {
  final ObjectBoxStore _store;

  ObjectBoxQuizzesLocalSource(this._store);

  QuizEntity? _findByServerId(String serverId) {
    final query = _store.quizzes.query(QuizEntity_.serverId.equals(serverId)).build();
    try {
      return query.findFirst();
    } finally {
      query.close();
    }
  }

  LocalQuizMeta _toDomainMeta(QuizEntity entity) {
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

  LocalAnswer _toDomainAnswer(AnswerEntity entity) {
    return LocalAnswer(
      serverId: entity.serverId,
      order: entity.order,
      text: entity.text,
      isCorrect: entity.isCorrect,
      imageUrl: entity.imageUrl,
      localImagePath: entity.localImagePath,
    );
  }

  LocalQuestion _toDomainQuestion(QuestionEntity entity) {
    final answers = entity.answers.map(_toDomainAnswer).toList();
    answers.sort((a, b) => a.order.compareTo(b.order));
    return LocalQuestion(
      serverId: entity.serverId,
      order: entity.order,
      text: entity.text,
      imageUrl: entity.imageUrl,
      localImagePath: entity.localImagePath,
      explanation: entity.explanation,
      openMatching: entity.openMatching,
      isMarkdownEnabled: entity.isMarkdownEnabled,
      answers: answers,
      type: entity.type,
    );
  }

  LocalQuiz _toDomainQuiz(QuizEntity entity) {
    final questions = entity.questions.map(_toDomainQuestion).toList();
    questions.sort((a, b) => a.order.compareTo(b.order));
    return LocalQuiz(meta: _toDomainMeta(entity), questions: questions);
  }

  LocalStudySession _toDomainSession(StudySessionEntity entity) {
    return LocalStudySession(
      quizServerId: entity.quizServerId,
      payloadJson: entity.payloadJson,
      updatedAt: entity.updatedAt,
    );
  }

  @override
  Future<void> clearStudySession() async {
    _store.store.runInTransaction(TxMode.write, () {
      _store.studySessions.removeAll();
    });
  }

  @override
  Future<void> delete(String serverId) async {
    _store.store.runInTransaction(TxMode.write, () {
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
    });
  }

  @override
  Future<bool> isDownloaded(String serverId) async {
    final entity = _findByServerId(serverId);
    return entity?.isDownloaded ?? false;
  }

  @override
  Future<LocalQuiz?> readByServerId(String serverId) async {
    final entity = _findByServerId(serverId);
    if (entity == null || !entity.isDownloaded) return null;
    return _toDomainQuiz(entity);
  }

  @override
  Future<LocalStudySession?> readStudySession() async {
    final session = _store.studySessions.getAll();
    if (session.isEmpty) return null;
    return _toDomainSession(session.first);
  }

  @override
  Future<void> saveStudySession(LocalStudySession session) async {
    _store.store.runInTransaction(TxMode.write, () {
      _store.studySessions.removeAll();
      _store.studySessions.put(
        StudySessionEntity(
          quizServerId: session.quizServerId,
          payloadJson: session.payloadJson,
          updatedAt: session.updatedAt,
        ),
      );
    });
  }

  @override
  Future<void> upsert(LocalQuiz quiz) async {
    _store.store.runInTransaction(TxMode.write, () {
      final existing = _findByServerId(quiz.meta.serverId);
      final QuizEntity quizEntity;

      if (existing != null) {
        final questionIds = <int>[];
        final answerIds = <int>[];
        for (final question in existing.questions) {
          questionIds.add(question.id);
          for (final answer in question.answers) {
            answerIds.add(answer.id);
          }
        }

        existing.questions.clear();
        existing.questions.applyToDb();
        if (answerIds.isNotEmpty) _store.answers.removeMany(answerIds);
        if (questionIds.isNotEmpty) _store.questions.removeMany(questionIds);

        existing
          ..title = quiz.meta.title
          ..description = quiz.meta.description
          ..creatorName = quiz.meta.creatorName
          ..folderLocalId = quiz.meta.folderLocalId
          ..version = quiz.meta.version
          ..archivedAt = quiz.meta.archivedAt
          ..deletedAt = quiz.meta.deletedAt
          ..lastUsedAt = quiz.meta.lastUsedAt
          ..canEdit = quiz.meta.canEdit
          ..isAnonymous = quiz.meta.isAnonymous
          ..questionCount = quiz.meta.questionCount
          ..averageRating = quiz.meta.averageRating
          ..reviewCount = quiz.meta.reviewCount
          ..userRating = quiz.meta.userRating
          ..lastStudiedAt = quiz.meta.lastStudiedAt ?? existing.lastStudiedAt
          ..updatedAt = quiz.meta.updatedAt
          ..lastSyncedAt = quiz.meta.lastSyncedAt;

        quizEntity = existing;
      } else {
        quizEntity = QuizEntity(
          serverId: quiz.meta.serverId,
          title: quiz.meta.title,
          description: quiz.meta.description,
          creatorName: quiz.meta.creatorName,
          folderLocalId: quiz.meta.folderLocalId,
          version: quiz.meta.version,
          archivedAt: quiz.meta.archivedAt,
          deletedAt: quiz.meta.deletedAt,
          lastUsedAt: quiz.meta.lastUsedAt,
          canEdit: quiz.meta.canEdit,
          isAnonymous: quiz.meta.isAnonymous,
          questionCount: quiz.meta.questionCount,
          averageRating: quiz.meta.averageRating,
          reviewCount: quiz.meta.reviewCount,
          userRating: quiz.meta.userRating,
          lastStudiedAt: quiz.meta.lastStudiedAt,
          updatedAt: quiz.meta.updatedAt,
          lastSyncedAt: quiz.meta.lastSyncedAt,
        );
      }

      quizEntity
        ..isDownloaded = true
        ..downloadedVersion = quiz.meta.version
        ..downloadedAt = quiz.meta.downloadedAt ?? DateTime.now();

      for (final question in quiz.questions) {
        final questionEntity = QuestionEntity(
          serverId: question.serverId,
          order: question.order,
          text: question.text,
          imageUrl: question.imageUrl,
          localImagePath: question.localImagePath,
          explanation: question.explanation,
          openMatching: question.openMatching,
          isMarkdownEnabled: question.isMarkdownEnabled,
          type: question.type,
        );

        for (final answer in question.answers) {
          questionEntity.answers.add(
            AnswerEntity(
              serverId: answer.serverId,
              order: answer.order,
              text: answer.text,
              isCorrect: answer.isCorrect,
              imageUrl: answer.imageUrl,
              localImagePath: answer.localImagePath,
            ),
          );
        }

        quizEntity.questions.add(questionEntity);
      }

      _store.quizzes.put(quizEntity);
    });
  }

  @override
  Stream<LocalQuiz?> watchByServerId(String serverId) {
    return _store.quizzes.query(QuizEntity_.serverId.equals(serverId)).watch(triggerImmediately: true).map((query) {
      final entity = query.findFirst();
      if (entity == null || !entity.isDownloaded) {
        return null;
      }
      return _toDomainQuiz(entity);
    });
  }
}
