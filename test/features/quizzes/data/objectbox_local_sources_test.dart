import "dart:io";

import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/core/database/objectbox_store.dart";
import "package:mobile_testownik/features/quizzes/data/objectbox_folders_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/objectbox_quiz_meta_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/objectbox_quizzes_local_source.dart";

import "local_sources_contract.dart";

void main() {
  late Directory tempDir;
  late ObjectBoxStore store;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync("objectbox_sources_test_");
    store = await ObjectBoxStore.create(userId: "test_user", customDirectory: tempDir.path);
  });

  tearDown(() {
    store.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  runLocalSourcesContract(
    () => (
      folders: ObjectBoxFoldersLocalSource(store),
      meta: ObjectBoxQuizMetaLocalSource(store),
      quizzes: ObjectBoxQuizzesLocalSource(store),
    ),
  );

  test("re-upsert and delete leave no orphaned questions or answers", () async {
    final quizzes = ObjectBoxQuizzesLocalSource(store);
    await quizzes.upsert(testQuiz("q-1", questionId: "old"));
    await quizzes.upsert(testQuiz("q-1", version: 2, questionId: "new"));
    expect(store.questions.count(), 1);
    expect(store.answers.count(), 1);

    await quizzes.delete("q-1");
    expect(store.questions.count(), 0);
    expect(store.answers.count(), 0);
  });
}
