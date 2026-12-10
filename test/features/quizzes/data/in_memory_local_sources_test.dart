import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_folders_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_meta_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_store.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quizzes_local_source.dart";

import "local_sources_contract.dart";

void main() {
  late InMemoryFoldersLocalSource folders;
  late InMemoryQuizStore store;

  setUp(() {
    folders = InMemoryFoldersLocalSource();
    store = InMemoryQuizStore();
  });

  tearDown(() async {
    await folders.dispose();
    await store.dispose();
  });

  runLocalSourcesContract(
    () => (folders: folders, meta: InMemoryQuizMetaLocalSource(store), quizzes: InMemoryQuizzesLocalSource(store)),
  );
}
