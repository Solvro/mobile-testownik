import "dart:io";

import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/core/database/database_corruption.dart";
import "package:mobile_testownik/core/database/database_migrator.dart";
import "package:mobile_testownik/core/database/entities/answer_entity.dart";
import "package:mobile_testownik/core/database/entities/database_meta_entity.dart";
import "package:mobile_testownik/core/database/entities/folder_entity.dart";
import "package:mobile_testownik/core/database/entities/question_entity.dart";
import "package:mobile_testownik/core/database/entities/quiz_entity.dart";
import "package:mobile_testownik/core/database/objectbox_store.dart";
import "package:mobile_testownik/objectbox.g.dart";
import "package:path/path.dart";

void main() {
  ObjectBoxStore? db;
  late Directory tempDir;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync("testownik_test_");
    db = await ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path);
  });

  tearDown(() {
    db?.close();
    tempDir.deleteSync(recursive: true);
  });

  test("saved folder survives after db restart", () async {
    final folderEntity = FolderEntity(
      localId: "local-uuid-123",
      name: "Math",
      createdAt: DateTime(2026, 11, 6),
      syncStatus: 2,
    );
    db!.folders.put(folderEntity);
    db!.close();

    db = await ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path);
    final savedFolders = db!.folders.getAll();

    expect(savedFolders.length, 1);
    expect(savedFolders.first.name, "Math");
    expect(savedFolders.first.localId, "local-uuid-123");
  });

  test("persists quiz, questions, and answers relations after db restart", () async {
    final quiz = QuizEntity(serverId: "server-quiz-id-0001", title: "Math Quiz", version: 1);
    final question = QuestionEntity(
      serverId: "server-question-id-0001",
      order: 0,
      text: "How many digits are in the number 1234",
      type: "single_choice",
    );
    final answers = [
      AnswerEntity(serverId: "server-answer-id-0001", order: 0, text: "1", isCorrect: false),
      AnswerEntity(serverId: "server-answer-id-0002", order: 1, text: "2", isCorrect: false),
      AnswerEntity(serverId: "server-answer-id-0003", order: 2, text: "3", isCorrect: false),
      AnswerEntity(serverId: "server-answer-id-0004", order: 3, text: "4", isCorrect: true),
    ];

    question.answers.addAll(answers);
    quiz.questions.add(question);

    final quizId = db!.quizzes.put(quiz);
    db!.close();

    db = await ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path);
    final savedQuiz = db!.quizzes.get(quizId);

    expect(savedQuiz, isNotNull);
    expect(savedQuiz!.questions.length, 1);

    final savedAnswers = savedQuiz.questions.first.answers;
    expect(savedAnswers.length, 4);

    final correctAnswer = savedAnswers.singleWhere((a) => a.order == 3);
    expect(correctAnswer.isCorrect, true);
    expect(correctAnswer.text, "4");
  });

  test("throws UniqueViolationException when saving folder with duplicate localId", () {
    final folder1 = FolderEntity(localId: "local-uuid-123", name: "English", createdAt: DateTime.now(), syncStatus: 0);
    final folder2 = FolderEntity(localId: "local-uuid-123", name: "Polish", createdAt: DateTime.now(), syncStatus: 0);

    db!.folders.put(folder1);
    expect(() => db!.folders.put(folder2), throwsA(isA<UniqueViolationException>()));
  });

  test("isolates data per userId and preserves it across reopening", () async {
    db!.folders.put(
      FolderEntity(localId: "folder-a", name: "User A Folder", createdAt: DateTime(2026, 11, 6), syncStatus: 0),
    );
    db!.quizzes.put(QuizEntity(serverId: "shared-quiz-1", title: "Shared Quiz", version: 1));
    db!.close();

    db = await ObjectBoxStore.create(userId: "user-b", customDirectory: tempDir.path);
    expect(db!.folders.getAll(), isEmpty);
    expect(db!.quizzes.getAll(), isEmpty);

    db!.quizzes.put(QuizEntity(serverId: "shared-quiz-1", title: "Shared Quiz", version: 1));
    expect(db!.quizzes.getAll().length, 1);
    db!.close();

    db = await ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path);
    final userAFolders = db!.folders.getAll();
    expect(userAFolders.length, 1);
    expect(userAFolders.first.name, "User A Folder");
  });

  test("throws ArgumentError for empty or path-unsafe userId", () async {
    await expectLater(ObjectBoxStore.create(userId: "", customDirectory: tempDir.path), throwsArgumentError);
    await expectLater(ObjectBoxStore.create(userId: "../escape", customDirectory: tempDir.path), throwsArgumentError);
    await expectLater(ObjectBoxStore.create(userId: "user/a", customDirectory: tempDir.path), throwsArgumentError);
  });

  test("initializes new database with current schemaVersion", () {
    final records = db!.databaseMeta.getAll();
    expect(records.length, 1);
    expect(records.first.schemaVersion, DatabaseMigrator.currentSchemaVersion);
  });

  test("migrates v1 database to v2 and backfills empty folderType", () async {
    final meta = db!.databaseMeta.getAll().first;
    meta.schemaVersion = 1;
    db!.databaseMeta.put(meta);
    final folders = [
      FolderEntity(
        localId: "folder-a",
        name: "User A Folder",
        folderType: "",
        createdAt: DateTime(2026, 11, 6),
        syncStatus: 0,
      ),
      FolderEntity(
        localId: "folder-b",
        name: "User A folder 2",
        folderType: "archive",
        createdAt: DateTime.now(),
        syncStatus: 0,
      ),
    ];
    db!.folders.putMany(folders);
    db!.close();

    db = await ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path);
    expect(db!.databaseMeta.getAll().first.schemaVersion, 2);
    expect(db!.folders.getAll().first.folderType, "regular");
    expect(db!.folders.getAll().last.folderType, "archive");
  });

  test("migrates unversioned database without meta record to current schemaVersion", () async {
    db!.databaseMeta.removeAll();
    db!.folders.put(
      FolderEntity(
        localId: "folder-a",
        name: "User A Folder",
        folderType: "",
        createdAt: DateTime(2026, 11, 6),
        syncStatus: 0,
      ),
    );
    db!.close();

    db = await ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path);
    final records = db!.databaseMeta.getAll();
    expect(records.length, 1);
    expect(records.first.schemaVersion, DatabaseMigrator.currentSchemaVersion);
    expect(db!.folders.getAll().first.folderType, "regular");
  });

  test("reports corrupt schemaVersion, refuses to open and keeps all data", () async {
    db!.folders.put(FolderEntity(localId: "folder-a", name: "Math", createdAt: DateTime(2026, 11, 6), syncStatus: 0));
    final meta = db!.databaseMeta.getAll().first;
    meta.schemaVersion = 99;
    db!.databaseMeta.put(meta);
    db!.close();

    final reports = <DatabaseCorruptionReport>[];
    await expectLater(
      ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path, onCorruptData: reports.add),
      throwsA(isA<DatabaseCorruptedException>()),
    );
    expect(reports.length, 1);
    expect(reports.first.entityType, "DatabaseMetaEntity");

    // Opened without the migrator to look inside. Also proves that the refused store was closed.
    final rawStore = await openStore(directory: join(tempDir.path, "user-a"));
    addTearDown(rawStore.close);
    expect(rawStore.box<DatabaseMetaEntity>().getAll().single.schemaVersion, 99);
    expect(rawStore.box<FolderEntity>().getAll().single.name, "Math");
  });
}
