import "dart:io";
import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/core/database/entities/answer_entity.dart";
import "package:mobile_testownik/core/database/entities/folder_entity.dart";
import "package:mobile_testownik/core/database/entities/question_entity.dart";
import "package:mobile_testownik/core/database/entities/quiz_entity.dart";
import "package:mobile_testownik/core/database/objectbox_store.dart";
import "package:objectbox/objectbox.dart";

void main() {
  ObjectBoxStore? db;
  late Directory tempDir;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync("testownik_test_");
    db = await ObjectBoxStore.create(customDirectory: tempDir.path);
  });

  tearDown(() {
    db?.close();
    tempDir.deleteSync(recursive: true);
  });

  test("saved folder will survive after db restart", () async {
    final folderEntity = FolderEntity(
      localId: "local-uuid-123",
      name: "Math",
      createdAt: DateTime(2026, 11, 6),
      syncStatus: 2,
    );
    db?.folders.put(folderEntity);
    db?.close();
    db = await ObjectBoxStore.create(customDirectory: tempDir.path);
    final List<FolderEntity> savedFolders = db!.folders.getAll();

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
      type: "normal",
    );
    final answer = AnswerEntity(serverId: "server-answer-id-0001", order: 0, text: "1", isCorrect: false);
    final answer2 = AnswerEntity(serverId: "server-answer-id-0002", order: 1, text: "2", isCorrect: false);
    final answer3 = AnswerEntity(serverId: "server-answer-id-0003", order: 2, text: "3", isCorrect: false);
    final answer4 = AnswerEntity(serverId: "server-answer-id-0004", order: 3, text: "4", isCorrect: true);

    question.answers.add(answer);
    question.answers.add(answer2);
    question.answers.add(answer3);
    question.answers.add(answer4);

    quiz.questions.add(question);

    final quizId = db!.quizzes.put(quiz);

    db?.close();
    db = await ObjectBoxStore.create(customDirectory: tempDir.path);

    final savedQuiz = db!.quizzes.get(quizId);

    expect(savedQuiz, isNotNull);
    expect(savedQuiz!.questions.length, 1);
    expect(savedQuiz.questions.first.answers.length, 4);
    expect(savedQuiz.questions.first.answers.last.isCorrect, true);
  });
  test("throws UniqueViolationException when saving folder with duplicate localId", () {
    final sameNameFolder = FolderEntity(
      localId: "local-uuid-123",
      name: "English",
      createdAt: DateTime.now(),
      syncStatus: 0,
    );
    final sameNameFolder1 = FolderEntity(
      localId: "local-uuid-123",
      name: "Polish",
      createdAt: DateTime.now(),
      syncStatus: 0,
    );

    db!.folders.put(sameNameFolder);
    expect(() => db!.folders.put(sameNameFolder1), throwsA(isA<UniqueViolationException>()));
  });
}
