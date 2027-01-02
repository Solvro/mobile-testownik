import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/quizzes/data/folders_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";
import "package:mobile_testownik/features/quizzes/data/quiz_meta_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_local_source.dart";

typedef LocalSources = ({FoldersLocalSource folders, QuizMetaLocalSource meta, QuizzesLocalSource quizzes});

LocalFolder testFolder(
  String localId, {
  String name = "Math",
  int quizzesCount = 0,
  String? serverId,
  String? parentLocalId,
  String folderType = "regular",
}) => LocalFolder(
  localId: localId,
  serverId: serverId,
  parentLocalId: parentLocalId,
  folderType: folderType,
  name: name,
  quizzesCount: quizzesCount,
  createdAt: DateTime(2026, 2, 14),
  syncStatus: 0,
);

LocalQuiz testQuiz(
  String serverId, {
  int version = 1,
  String questionId = "quest-1",
  DateTime? downloadedAt,
  DateTime? lastStudiedAt,
}) {
  return LocalQuiz(
    meta: LocalQuizMeta(
      serverId: serverId,
      title: "Title v$version",
      version: version,
      downloadedAt: downloadedAt,
      lastStudiedAt: lastStudiedAt,
    ),
    questions: [
      LocalQuestion(
        serverId: questionId,
        order: 0,
        text: "2 + 2 = ?",
        type: "single",
        answers: [LocalAnswer(serverId: "$questionId-a", order: 0, text: "4", isCorrect: true)],
      ),
    ],
  );
}

/// Behavior every local source implementation must share.
/// [sources] is called inside each test, after the caller's `setUp`.
void runLocalSourcesContract(LocalSources Function() sources) {
  group("FoldersLocalSource", () {
    test("upsert, read, update without duplicate and delete", () async {
      final folders = sources().folders;
      await folders.upsert(testFolder("f-1"));
      expect((await folders.readByLocalId("f-1"))?.name, "Math");

      await folders.upsert(testFolder("f-1", name: "Physics"));
      expect((await folders.readAll()).map((f) => f.name), ["Physics"]);

      await folders.delete("f-1");
      await folders.delete("missing");
      expect(await folders.readAll(), isEmpty);
      expect(await folders.readByLocalId("f-1"), isNull);
    });

    test("failed upsertAll writes nothing", () async {
      final folders = sources().folders;
      await folders.upsert(testFolder("f-1", serverId: "s-1"));

      await expectLater(folders.upsertAll([testFolder("f-2"), testFolder("f-3", serverId: "s-1")]), throwsA(anything));
      expect((await folders.readAll()).map((f) => f.localId), ["f-1"]);
    });

    test("replaceAll removes folders missing from the new list", () async {
      final folders = sources().folders;
      await folders.upsertAll([testFolder("f-1"), testFolder("f-2"), testFolder("f-3")]);
      await folders.replaceAll([testFolder("f-1"), testFolder("f-2")]);

      expect((await folders.readAll()).map((f) => f.localId).toList(), ["f-1", "f-2"]);
    });

    test("upsert keeps quizzesCount", () async {
      final folders = sources().folders;
      await folders.upsert(testFolder("f-1", serverId: "s-1", quizzesCount: 3));

      expect((await folders.readByLocalId("f-1"))?.quizzesCount, 3);
    });

    test("watchAll emits current state, then every change", () async {
      final folders = sources().folders;
      await folders.upsert(testFolder("f-1"));

      final expectation = expectLater(
        folders.watchAll().map((list) => list.map((f) => f.localId).toList()),
        emitsInOrder([
          ["f-1"],
          ["f-1", "f-2"],
          ["f-2"],
        ]),
      );
      await pumpEventQueue();
      await folders.upsert(testFolder("f-2"));
      await pumpEventQueue();
      await folders.delete("f-1");
      await expectation;
    });
  });

  group("QuizMetaLocalSource", () {
    test("upsert of new metadata never marks quiz as downloaded", () async {
      final (folders: _, :meta, :quizzes) = sources();
      await meta.upsert(
        LocalQuizMeta(
          serverId: "q-1",
          title: "Title",
          version: 1,
          isDownloaded: true,
          downloadedVersion: 1,
          downloadedAt: DateTime(2026),
        ),
      );

      final stored = await meta.readByServerId("q-1");
      expect(stored?.title, "Title");
      expect(stored?.isDownloaded, isFalse);
      expect(stored?.downloadedVersion, isNull);
      expect(stored?.downloadedAt, isNull);
      expect(await quizzes.isDownloaded("q-1"), isFalse);
      expect(await quizzes.readByServerId("q-1"), isNull);
    });

    test("upsertAll keeps downloaded content, flags and lastStudiedAt", () async {
      final (folders: _, :meta, :quizzes) = sources();
      final downloadedAt = DateTime(2026, 2, 10, 12);
      final lastStudiedAt = DateTime(2026, 2, 11);
      await quizzes.upsert(testQuiz("q-1", downloadedAt: downloadedAt, lastStudiedAt: lastStudiedAt));

      await meta.upsertAll(const [
        LocalQuizMeta(serverId: "q-1", title: "New title", version: 2),
        LocalQuizMeta(serverId: "q-2", title: "Other", version: 1),
      ]);

      final stored = await meta.readByServerId("q-1");
      expect(stored?.title, "New title");
      expect(stored?.version, 2);
      expect(stored?.isDownloaded, isTrue);
      expect(stored?.downloadedVersion, 1);
      expect(stored?.downloadedAt, downloadedAt);
      expect(stored?.lastStudiedAt, lastStudiedAt);
      expect((await quizzes.readByServerId("q-1"))?.questions.single.text, "2 + 2 = ?");
      expect((await meta.readAll()).map((m) => m.serverId), ["q-1", "q-2"]);
    });

    test("delete removes the quiz with its content", () async {
      final (folders: _, :meta, :quizzes) = sources();
      await quizzes.upsert(testQuiz("q-1"));
      await meta.delete("q-1");
      expect(await meta.readAll(), isEmpty);
      expect(await quizzes.isDownloaded("q-1"), isFalse);
    });

    test("syncAll adds, updates and removes quizzes", () async {
      final source = sources().meta;
      await source.upsertAll([
        const LocalQuizMeta(serverId: "q-1", title: "Title", version: 1),
        const LocalQuizMeta(serverId: "q-2", title: "Title", version: 1),
      ]);

      await source.syncAll([
        const LocalQuizMeta(serverId: "q-2", title: "Title 2", version: 1),
        const LocalQuizMeta(serverId: "q-3", title: "Title", version: 1),
      ]);

      expect((await source.readAll()).map((m) => m.serverId), ["q-2", "q-3"]);
      expect((await source.readByServerId("q-2"))?.title, "Title 2");
    });

    test("syncAll keeps downloaded content", () async {
      final (folders: _, :meta, :quizzes) = sources();
      await quizzes.upsert(
        const LocalQuiz(
          meta: LocalQuizMeta(serverId: "q-1", title: "History", version: 1),
          questions: [
            LocalQuestion(
              serverId: "quest-b",
              order: 2,
              text: "Second",
              type: "single",
              answers: [
                LocalAnswer(serverId: "a-2", order: 1, text: "B", isCorrect: false),
                LocalAnswer(serverId: "a-1", order: 0, text: "A", isCorrect: true),
              ],
            ),
          ],
        ),
      );

      await meta.syncAll([const LocalQuizMeta(serverId: "q-1", title: "History", version: 2)]);

      final quiz = await meta.readByServerId("q-1");
      expect(quiz?.isDownloaded, true);
      expect(quiz?.version, 2);
      expect(quiz?.downloadedVersion, 1);
      expect((await quizzes.readByServerId("q-1"))?.questions.single.text, "Second");
    });

    test("syncAll with empty list removes quizzes with content", () async {
      final (folders: _, :meta, :quizzes) = sources();
      await quizzes.upsert(testQuiz("q-1"));

      await meta.syncAll([]);

      expect(await meta.readAll(), isEmpty);
      expect(await quizzes.readByServerId("q-1"), isNull);
    });

    test("syncAll keeps known questionCount", () async {
      final source = sources().meta;
      await source.upsert(const LocalQuizMeta(serverId: "q-1", title: "Title", version: 1, questionCount: 10));

      await source.syncAll(const [
        LocalQuizMeta(serverId: "q-1", title: "Title", version: 1),
        LocalQuizMeta(serverId: "q-2", title: "Title", version: 1),
      ]);

      expect((await source.readByServerId("q-1"))?.questionCount, 10);
      final added = await source.readByServerId("q-2");
      expect(added, isNotNull);
      expect(added?.questionCount, isNull);
    });

    test("syncAll emits only the final list", () async {
      final source = sources().meta;
      await source.upsert(const LocalQuizMeta(serverId: "q-1", title: "Title", version: 1));

      final expectation = expectLater(
        source.watchAll().map((list) => list.map((m) => m.serverId).toList()),
        emitsInOrder([
          ["q-1"],
          ["q-2"],
        ]),
      );
      await pumpEventQueue();
      await source.syncAll(const [LocalQuizMeta(serverId: "q-2", title: "Title", version: 1)]);
      await expectation;
    });

    test("watchAll emits current state and quizzes downloaded later", () async {
      final (folders: _, :meta, :quizzes) = sources();
      final expectation = expectLater(
        meta.watchAll().map((list) => list.map((m) => m.isDownloaded).toList()),
        emitsInOrder([
          <bool>[],
          [true],
        ]),
      );
      await pumpEventQueue();
      await quizzes.upsert(testQuiz("q-1"));
      await expectation;
    });
  });

  group("QuizzesLocalSource", () {
    test("upsert saves full quiz sorted by order", () async {
      final quizzes = sources().quizzes;
      await quizzes.upsert(
        const LocalQuiz(
          meta: LocalQuizMeta(serverId: "q-1", title: "History", version: 3),
          questions: [
            LocalQuestion(
              serverId: "quest-b",
              order: 2,
              text: "Second",
              type: "single",
              answers: [
                LocalAnswer(serverId: "a-2", order: 1, text: "B", isCorrect: false),
                LocalAnswer(serverId: "a-1", order: 0, text: "A", isCorrect: true),
              ],
            ),
            LocalQuestion(serverId: "quest-a", order: 1, text: "First", type: "single"),
          ],
        ),
      );

      expect(await quizzes.isDownloaded("q-1"), isTrue);
      final loaded = (await quizzes.readByServerId("q-1"))!;
      expect(loaded.meta.downloadedVersion, 3);
      expect(loaded.meta.downloadedAt, isNotNull);
      expect(loaded.questions.map((q) => q.serverId), ["quest-a", "quest-b"]);
      expect(loaded.questions[1].answers.map((a) => a.serverId), ["a-1", "a-2"]);
    });

    test("re-upsert replaces old questions", () async {
      final quizzes = sources().quizzes;
      await quizzes.upsert(testQuiz("q-1", questionId: "old"));
      await quizzes.upsert(testQuiz("q-1", version: 2, questionId: "new"));

      final loaded = (await quizzes.readByServerId("q-1"))!;
      expect(loaded.meta.downloadedVersion, 2);
      expect(loaded.questions.map((q) => q.serverId), ["new"]);
    });

    test("failed upsert keeps the previous quiz intact", () async {
      final quizzes = sources().quizzes;
      await quizzes.upsert(testQuiz("q-1", questionId: "taken"));
      await quizzes.upsert(testQuiz("q-2", questionId: "old"));

      await expectLater(quizzes.upsert(testQuiz("q-2", version: 2, questionId: "taken")), throwsA(anything));

      final loaded = (await quizzes.readByServerId("q-2"))!;
      expect(loaded.meta.version, 1);
      expect(loaded.questions.single.serverId, "old");
      expect(loaded.questions.single.answers, hasLength(1));
    });

    test("delete removes only the given quiz", () async {
      final (folders: _, :meta, :quizzes) = sources();
      await quizzes.upsert(testQuiz("q-1"));
      await quizzes.upsert(testQuiz("q-2", questionId: "quest-2"));
      await quizzes.delete("q-1");
      await quizzes.delete("missing");
      expect(await quizzes.readByServerId("q-1"), isNull);
      expect((await meta.readAll()).map((m) => m.serverId), ["q-2"]);
    });

    test("watchByServerId emits null, downloaded quiz, then null after delete", () async {
      final quizzes = sources().quizzes;
      final expectation = expectLater(
        quizzes.watchByServerId("q-1").map((quiz) => quiz?.questions.single.serverId),
        emitsInOrder([null, "quest-1", null]),
      );
      await pumpEventQueue();
      await quizzes.upsert(testQuiz("q-1"));
      await pumpEventQueue();
      await quizzes.delete("q-1");
      await expectation;
    });

    test("study session save, overwrite and clear", () async {
      final quizzes = sources().quizzes;
      expect(await quizzes.readStudySession(), isNull);
      for (final id in ["q-1", "q-2"]) {
        await quizzes.saveStudySession(
          LocalStudySession(quizServerId: id, payloadJson: '{"index": 3}', updatedAt: DateTime(2026, 3)),
        );
        expect((await quizzes.readStudySession())?.quizServerId, id);
      }
      await quizzes.clearStudySession();
      expect(await quizzes.readStudySession(), isNull);
    });
  });
}
