import "dart:io";

import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/core/database/objectbox_store.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";
import "package:mobile_testownik/features/quizzes/data/objectbox_folders_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/objectbox_quiz_meta_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/objectbox_quizzes_local_source.dart";

void main() {
  late Directory tempDir;
  late ObjectBoxStore store;
  late ObjectBoxFoldersLocalSource foldersSource;
  late ObjectBoxQuizMetaLocalSource metaSource;
  late ObjectBoxQuizzesLocalSource quizzesSource;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync("objectbox_sources_test_");
    store = await ObjectBoxStore.create(userId: "test_user", customDirectory: tempDir.path);
    foldersSource = ObjectBoxFoldersLocalSource(store);
    metaSource = ObjectBoxQuizMetaLocalSource(store);
    quizzesSource = ObjectBoxQuizzesLocalSource(store);
  });

  tearDown(() {
    store.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group("ObjectBoxFoldersLocalSource", () {
    test("upsert, read, update without duplicate and delete", () async {
      final folder = LocalFolder(
        localId: "f-1",
        name: "Math",
        folderType: "custom",
        createdAt: DateTime(2026, 2, 14),
        syncStatus: 0,
      );

      await foldersSource.upsert(folder);
      expect((await foldersSource.readAll()).length, 1);
      expect((await foldersSource.readByLocalId("f-1"))?.name, "Math");

      await foldersSource.upsert(
        LocalFolder(localId: "f-1", name: "Physics", folderType: "custom", createdAt: DateTime(2026), syncStatus: 1),
      );

      final all = await foldersSource.readAll();
      expect(all.length, 1);
      expect(all.first.name, "Physics");

      await foldersSource.delete("f-1");
      expect(await foldersSource.readAll(), isEmpty);
    });

    test("watchAll emits updated list on upsert", () async {
      final stream = foldersSource.watchAll();

      final futureEmissions = expectLater(
        stream,
        emitsInOrder([
          isEmpty,
          predicate<List<LocalFolder>>((list) => list.length == 1 && list.first.localId == "f-2"),
        ]),
      );

      await Future<void>.delayed(Duration.zero);

      await foldersSource.upsert(
        LocalFolder(localId: "f-2", name: "Math", folderType: "custom", createdAt: DateTime(2026, 1, 2), syncStatus: 0),
      );

      await futureEmissions;
    });
  });

  group("ObjectBoxQuizMetaLocalSource", () {
    test("upsert metadata does NOT overwrite downloaded quiz content or flags", () async {
      final downloadedAt = DateTime(2026, 2, 10, 12);

      await quizzesSource.upsert(
        LocalQuiz(
          meta: LocalQuizMeta(serverId: "q-1", title: "Old title", version: 1, downloadedAt: downloadedAt),
          questions: const [
            LocalQuestion(
              serverId: "quest-1",
              order: 0,
              text: "2 + 2 = ?",
              type: "single",
              answers: [LocalAnswer(serverId: "a-1", order: 0, text: "4", isCorrect: true)],
            ),
          ],
        ),
      );
      await metaSource.upsert(const LocalQuizMeta(serverId: "q-1", title: "New Api Title", version: 2));

      final meta = await metaSource.readByServerId("q-1");
      expect(meta?.title, "New Api Title");
      expect(meta?.version, 2);
      expect(meta?.isDownloaded, isTrue);
      expect(meta?.downloadedVersion, 1);
      expect(meta?.downloadedAt, downloadedAt);

      final fullQuiz = await quizzesSource.readByServerId("q-1");
      expect(fullQuiz?.questions.length, 1);
      expect(fullQuiz?.questions.first.text, "2 + 2 = ?");
    });
  });

  group("ObjectBoxQuizzesLocalSource", () {
    test("upsert saves full quiz and readByServerId sorts questions and answers by order", () async {
      await quizzesSource.upsert(
        const LocalQuiz(
          meta: LocalQuizMeta(serverId: "q-2", title: "History", version: 1),
          questions: [
            LocalQuestion(
              serverId: "quest-b",
              order: 2,
              text: "Second question",
              type: "single",
              answers: [
                LocalAnswer(serverId: "a-2", order: 1, text: "Answer B", isCorrect: false),
                LocalAnswer(serverId: "a-1", order: 0, text: "Answer A", isCorrect: true),
              ],
            ),
            LocalQuestion(serverId: "quest-a", order: 1, text: "First question", type: "single"),
          ],
        ),
      );

      expect(await quizzesSource.isDownloaded("q-2"), isTrue);

      final loaded = await quizzesSource.readByServerId("q-2");
      expect(loaded, isNotNull);
      expect(loaded!.questions.map((q) => q.serverId), ["quest-a", "quest-b"]);
      expect(loaded.questions[1].answers.map((a) => a.serverId), ["a-1", "a-2"]);
    });

    test("re-upserting quiz replaces old questions without leaving orphans", () async {
      await quizzesSource.upsert(
        const LocalQuiz(
          meta: LocalQuizMeta(serverId: "q-3", title: "V1", version: 1),
          questions: [
            LocalQuestion(
              serverId: "old-q",
              order: 0,
              text: "Old",
              type: "single",
              answers: [LocalAnswer(serverId: "old-a", order: 0, text: "A", isCorrect: true)],
            ),
          ],
        ),
      );

      await quizzesSource.upsert(
        const LocalQuiz(
          meta: LocalQuizMeta(serverId: "q-3", title: "V2", version: 2),
          questions: [
            LocalQuestion(
              serverId: "new-q",
              order: 0,
              text: "New",
              type: "single",
              answers: [LocalAnswer(serverId: "new-a", order: 0, text: "B", isCorrect: true)],
            ),
          ],
        ),
      );

      expect(store.questions.count(), 1);
      expect(store.answers.count(), 1);
      expect((await quizzesSource.readByServerId("q-3"))?.questions.first.serverId, "new-q");
    });

    test("study session save, read and clear", () async {
      expect(await quizzesSource.readStudySession(), isNull);

      final session = LocalStudySession(quizServerId: "q-1", payloadJson: '{"index": 3}', updatedAt: DateTime(2026, 3));

      await quizzesSource.saveStudySession(session);
      final loaded = await quizzesSource.readStudySession();
      expect(loaded?.quizServerId, "q-1");
      expect(loaded?.payloadJson, '{"index": 3}');

      await quizzesSource.clearStudySession();
      expect(await quizzesSource.readStudySession(), isNull);
    });
  });
}
