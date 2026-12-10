import "dart:io";

import "package:path/path.dart";
import "package:path_provider/path_provider.dart";

import "../../objectbox.g.dart";
import "database_corruption.dart";
import "database_migrator.dart";
import "entities/answer_entity.dart";
import "entities/database_meta_entity.dart";
import "entities/folder_entity.dart";
import "entities/question_entity.dart";
import "entities/quiz_entity.dart";
import "entities/study_session_entity.dart";

class ObjectBoxStore {
  static final _validUserIdPattern = RegExp(r"^[a-zA-Z0-9_-]+$");

  final Store store;
  final String userId;

  ObjectBoxStore._create(this.store, this.userId);

  static Future<ObjectBoxStore> create({
    required String userId,
    String? customDirectory,
    DatabaseCorruptionReporter? onCorruptData,
  }) async {
    final sanitizedUserId = _validateUserId(userId);

    final String dirPath;
    if (customDirectory != null) {
      dirPath = join(customDirectory, sanitizedUserId);
    } else {
      final docsDir = await getApplicationDocumentsDirectory();
      dirPath = join(docsDir.path, "testownik_obx", sanitizedUserId);
    }

    Directory(dirPath).createSync(recursive: true);

    final store = await openStore(directory: dirPath);
    try {
      DatabaseMigrator.migrate(store, onCorruptData: onCorruptData);
    } on Object {
      // The files stay untouched, but the directory must not stay open.
      store.close();
      rethrow;
    }
    return ObjectBoxStore._create(store, sanitizedUserId);
  }

  static String _validateUserId(String userId) {
    final trimmed = userId.trim();
    if (trimmed.isEmpty || !_validUserIdPattern.hasMatch(trimmed)) {
      throw ArgumentError.value(
        userId,
        "userId",
        "Must be non-empty and contain only alphanumeric characters, hyphens, or underscores.",
      );
    }
    return trimmed;
  }

  Box<FolderEntity> get folders => store.box<FolderEntity>();
  Box<QuizEntity> get quizzes => store.box<QuizEntity>();
  Box<QuestionEntity> get questions => store.box<QuestionEntity>();
  Box<AnswerEntity> get answers => store.box<AnswerEntity>();
  Box<DatabaseMetaEntity> get databaseMeta => store.box<DatabaseMetaEntity>();
  Box<StudySessionEntity> get studySessions => store.box<StudySessionEntity>();
  void close() => store.close();
}
