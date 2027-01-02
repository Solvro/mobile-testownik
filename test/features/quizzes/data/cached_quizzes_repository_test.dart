import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/core/network/api_failure.dart";
import "package:mobile_testownik/features/quizzes/data/cached_quizzes_repository.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_meta_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_store.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quizzes_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_remote_source.dart";

import "local_sources_contract.dart";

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

  test("watchQuizzesInFolder returns only quizzes from the folder", () async {
    final remote = FakeQuizzesRemoteSource();
    final local = InMemoryQuizMetaLocalSource(InMemoryQuizStore());
    final repository = CachedQuizzesRepository(local, remote);

    final items = [
      const LocalQuizMeta(serverId: "q-1", title: "Analiza Matematyczna", folderLocalId: "f-1", version: 1),
      const LocalQuizMeta(serverId: "q-2", title: "Algebra Matematyczna", folderLocalId: "f-2", version: 1),
      const LocalQuizMeta(serverId: "q-3", title: "Fizyka", version: 1),
    ];

    await local.upsertAll(items);

    final quizzes = await repository.watchQuizzesInFolder("f-1").first;

    expect(quizzes.map((q) => q.id).toList(), ["q-1"]);
  });

  test("watchQuizzesWithoutFolder returns only quizzes without a folder", () async {
    final remote = FakeQuizzesRemoteSource();
    final local = InMemoryQuizMetaLocalSource(InMemoryQuizStore());
    final repository = CachedQuizzesRepository(local, remote);

    await local.upsertAll(const [
      LocalQuizMeta(serverId: "q-1", title: "Analiza Matematyczna", folderLocalId: "f-1", version: 1),
      LocalQuizMeta(serverId: "q-2", title: "Algebra", folderLocalId: "f-2", version: 1),
      LocalQuizMeta(serverId: "q-3", title: "Fizyka", version: 1),
    ]);

    final quizzes = await repository.watchQuizzesWithoutFolder().first;

    expect(quizzes.map((q) => q.id).toList(), ["q-3"]);
  });

  test("watchRecent returns newest used quizzes up to the limit", () async {
    final remote = FakeQuizzesRemoteSource();
    final local = InMemoryQuizMetaLocalSource(InMemoryQuizStore());
    final repository = CachedQuizzesRepository(local, remote);

    await local.upsertAll([
      LocalQuizMeta(serverId: "q-1", title: "Analiza Matematyczna", version: 1, lastUsedAt: DateTime(2026, 3)),
      const LocalQuizMeta(serverId: "q-2", title: "Algebra", version: 1),
      LocalQuizMeta(serverId: "q-3", title: "Fizyka", version: 1, lastUsedAt: DateTime(2026, 3, 3)),
      LocalQuizMeta(serverId: "q-4", title: "Logika", version: 1, lastUsedAt: DateTime(2026, 3, 2)),
    ]);

    final limited = await repository.watchRecent(limit: 2).first;
    expect(limited.map((q) => q.id).toList(), ["q-3", "q-4"]);

    final all = await repository.watchRecent().first;
    expect(all.map((q) => q.id).toList(), ["q-3", "q-4", "q-1"]);
  });

  test("marks only downloaded quizzes with an older version as outdated", () async {
    final remote = FakeQuizzesRemoteSource();
    final store = InMemoryQuizStore();
    final local = InMemoryQuizMetaLocalSource(store);
    final repository = CachedQuizzesRepository(local, remote);

    // Both sources share one store, so the quiz downloaded here is visible in local.
    await InMemoryQuizzesLocalSource(store).upsert(testQuiz("q-1"));
    final beforeRefresh = await repository.watchQuizzesWithoutFolder().first;
    expect(beforeRefresh.single.isOutdated, isFalse);

    remote.items = const [
      LocalQuizMeta(serverId: "q-1", title: "Analiza Matematyczna", version: 2),
      LocalQuizMeta(serverId: "q-2", title: "Algebra", version: 1),
    ];
    await repository.refresh();

    final quizzes = await repository.watchQuizzesWithoutFolder().first;
    expect({for (final quiz in quizzes) quiz.id: quiz.isOutdated}, {"q-1": true, "q-2": false});
  });

  test("watchRecent uses the newer of server and local dates", () async {
    final remote = FakeQuizzesRemoteSource();
    final local = InMemoryQuizMetaLocalSource(InMemoryQuizStore());
    final repository = CachedQuizzesRepository(local, remote);

    await local.upsertAll([
      LocalQuizMeta(
        serverId: "q-1",
        title: "Analiza Matematyczna",
        version: 1,
        lastUsedAt: DateTime(2026, 3),
        lastStudiedAt: DateTime(2026, 3, 5),
      ),
      LocalQuizMeta(serverId: "q-2", title: "Algebra", version: 1, lastUsedAt: DateTime(2026, 3, 3)),
      LocalQuizMeta(serverId: "q-3", title: "Fizyka", version: 1, lastStudiedAt: DateTime(2026, 3, 2)),
      LocalQuizMeta(
        serverId: "q-4",
        title: "Logika",
        version: 1,
        lastUsedAt: DateTime(2026, 3, 4),
        lastStudiedAt: DateTime(2026, 3),
      ),
    ]);

    final quizzes = await repository.watchRecent().first;
    expect(quizzes.map((q) => q.id).toList(), ["q-1", "q-4", "q-2", "q-3"]);
    expect(quizzes.first.lastUsedAt, DateTime(2026, 3, 5));
  });

  test("refresh removes soft-deleted quizzes with downloaded content", () async {
    final remote = FakeQuizzesRemoteSource();
    final store = InMemoryQuizStore();
    final local = InMemoryQuizMetaLocalSource(store);
    final downloaded = InMemoryQuizzesLocalSource(store);
    final repository = CachedQuizzesRepository(local, remote);

    await downloaded.upsert(testQuiz("q-1"));

    remote.items = [
      LocalQuizMeta(serverId: "q-1", title: "Analiza Matematyczna", version: 2, deletedAt: DateTime(2027)),
      const LocalQuizMeta(serverId: "q-2", title: "Algebra", version: 1),
    ];

    await repository.refresh();
    expect((await local.readAll()).map((q) => q.serverId).toList(), ["q-2"]); // after refresh q-1 should be deleted
    expect(await downloaded.readByServerId("q-1"), isNull);
  });
}
