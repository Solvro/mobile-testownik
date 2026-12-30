import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/core/network/api_failure.dart";
import "package:mobile_testownik/features/quizzes/data/cached_quizzes_repository.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_meta_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_store.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_remote_source.dart";

class FakeQuizzesRemoteSource implements QuizzesRemoteSource {
  List<LocalQuizMeta> items = [];
  ApiFailure? failure;

  @override
  Future<List<LocalQuizMeta>> fetchAll() async {
    if (failure != null) {
      throw failure!;
    }
    return items;
  }
}

void main() {
  test("refresh saves quizzes from the server", () async {
    final remote = FakeQuizzesRemoteSource();
    final local = InMemoryQuizMetaLocalSource(InMemoryQuizStore());
    final repository = CachedQuizzesRepository(local, remote);

    await local.upsertAll([
      const LocalQuizMeta(serverId: "q-1", title: "Analiza Matematyczna", version: 1),
      const LocalQuizMeta(serverId: "q-2", title: "Analiza Matematyczna 2", version: 1),
    ]);

    remote.items = [
      const LocalQuizMeta(serverId: "q-2", title: "Analiza Matematyczna 2.1", version: 1),
      const LocalQuizMeta(serverId: "q-3", title: "Analiza Matematyczna 3", version: 1),
    ];

    await repository.refresh();

    expect((await local.readAll()).map((q) => q.serverId).toList(), ["q-2", "q-3"]);
    expect((await local.readByServerId("q-2"))?.title, "Analiza Matematyczna 2.1");
  });

  test("refresh keeps local quizzes when offline", () async {
    final remote = FakeQuizzesRemoteSource();
    final local = InMemoryQuizMetaLocalSource(InMemoryQuizStore());
    final repository = CachedQuizzesRepository(local, remote);

    await local.upsertAll([
      const LocalQuizMeta(serverId: "q-1", title: "Analiza Matematyczna", version: 1),
      const LocalQuizMeta(serverId: "q-2", title: "Analiza Matematyczna 2", version: 1),
    ]);

    remote.failure = const OfflineFailure();

    await expectLater(repository.refresh, throwsA(isA<OfflineFailure>()));

    expect((await local.readAll()).map((q) => q.serverId).toList(), ["q-1", "q-2"]);
  });
}
