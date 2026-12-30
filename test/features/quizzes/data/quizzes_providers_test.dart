import "package:flutter_test/flutter_test.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_meta_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_quiz_store.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_local_source_providers.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_providers.dart";

import "cached_quizzes_repository_test.dart";

void main() {
  test("quizzesInFolderProvider updates after refresh", () async {
    final remote = FakeQuizzesRemoteSource();
    remote.items = [
      const LocalQuizMeta(serverId: "q-1", title: "Matematyka", version: 1, folderLocalId: "f-1"),
      const LocalQuizMeta(serverId: "q-2", title: "Matematyka 2", version: 1),
    ];

    final container = ProviderContainer.test(
      overrides: [
        quizMetaLocalSourceProvider.overrideWithValue(InMemoryQuizMetaLocalSource(InMemoryQuizStore())),
        quizzesRemoteSourceProvider.overrideWithValue(remote),
      ],
    );

    container.listen(quizzesInFolderProvider("f-1"), (previous, next) {});

    await container.read(quizzesRepositoryProvider).refresh();
    await pumpEventQueue();
    final quizzes = container.read(quizzesInFolderProvider("f-1")).requireValue;

    expect(quizzes.map((q) => q.id).toList(), ["q-1"]);
  });

  test("quizzesWithoutFolderProvider updates after refresh", () async {
    final remote = FakeQuizzesRemoteSource();
    remote.items = [
      const LocalQuizMeta(serverId: "q-1", title: "Matematyka", version: 1, folderLocalId: "f-1"),
      const LocalQuizMeta(serverId: "q-2", title: "Matematyka 2", version: 1),
    ];

    final container = ProviderContainer.test(
      overrides: [
        quizMetaLocalSourceProvider.overrideWithValue(InMemoryQuizMetaLocalSource(InMemoryQuizStore())),
        quizzesRemoteSourceProvider.overrideWithValue(remote),
      ],
    );

    container.listen(quizzesWithoutFolderProvider, (previous, next) {});

    await container.read(quizzesRepositoryProvider).refresh();
    await pumpEventQueue();

    final quizzes = container.read(quizzesWithoutFolderProvider).requireValue;

    expect(quizzes.map((q) => q.id).toList(), ["q-2"]);
  });

  test("recentQuizzesProvider updates after refresh", () async {
    final remote = FakeQuizzesRemoteSource();
    remote.items = [
      LocalQuizMeta(
        serverId: "q-1",
        title: "Matematyka",
        version: 1,
        folderLocalId: "f-1",
        lastUsedAt: DateTime(2026, 3),
      ),
      const LocalQuizMeta(serverId: "q-2", title: "Matematyka 2", version: 1),
    ];

    final container = ProviderContainer.test(
      overrides: [
        quizMetaLocalSourceProvider.overrideWithValue(InMemoryQuizMetaLocalSource(InMemoryQuizStore())),
        quizzesRemoteSourceProvider.overrideWithValue(remote),
      ],
    );

    container.listen(recentQuizzesProvider, (previous, next) {});

    await container.read(quizzesRepositoryProvider).refresh();
    await pumpEventQueue();

    final quizzes = container.read(recentQuizzesProvider).requireValue;

    expect(quizzes.map((q) => q.id).toList(), ["q-1"]);
  });

  test("initialQuizzesRefreshProvider downloads quizzes into the local database", () async {
    final remote = FakeQuizzesRemoteSource();
    remote.items = [
      const LocalQuizMeta(serverId: "q-1", title: "Matematyka", version: 1, folderLocalId: "f-1"),
      const LocalQuizMeta(serverId: "q-2", title: "Matematyka 2", version: 1),
    ];

    final local = InMemoryQuizMetaLocalSource(InMemoryQuizStore());

    final container = ProviderContainer.test(
      overrides: [
        quizMetaLocalSourceProvider.overrideWithValue(local),
        quizzesRemoteSourceProvider.overrideWithValue(remote),
      ],
    );
    await container.read(initialQuizzesRefreshProvider.future);
    expect((await local.readAll()).map((q) => q.serverId).toList(), ["q-1", "q-2"]);
  });
}
