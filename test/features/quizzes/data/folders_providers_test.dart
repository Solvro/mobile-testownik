import "package:flutter_test/flutter_test.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:mobile_testownik/features/quizzes/data/folders_providers.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_folders_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_local_source_providers.dart";

import "cached_folders_repository_test.dart";
import "local_sources_contract.dart";

void main() {
  test("rootFoldersProvider updates after refresh", () async {
    final remote = FakeFoldersRemoteSource();
    remote.folders = [testFolder("f-1"), testFolder("f-2", parentLocalId: "f-1")];

    final container = ProviderContainer.test(
      overrides: [
        foldersLocalSourceProvider.overrideWithValue(InMemoryFoldersLocalSource()),
        foldersRemoteSourceProvider.overrideWithValue(remote),
      ],
    );

    container.listen(rootFoldersProvider, (previous, next) {});

    await container.read(foldersRepositoryProvider).refresh();
    await pumpEventQueue();

    final folders = container.read(rootFoldersProvider).requireValue;
    expect(folders.map((f) => f.id).toList(), ["f-2"]);
  });

  test("subFoldersProvider return direct subfolder of given folder after refresh", () async {
    final remote = FakeFoldersRemoteSource();
    remote.folders = [testFolder("f-2"), testFolder("f-2a", parentLocalId: "f-2")];

    final container = ProviderContainer.test(
      overrides: [
        foldersLocalSourceProvider.overrideWithValue(InMemoryFoldersLocalSource()),
        foldersRemoteSourceProvider.overrideWithValue(remote),
      ],
    );

    container.listen(subFoldersProvider("f-2"), (previous, next) {});
    await container.read(foldersRepositoryProvider).refresh();
    await pumpEventQueue();

    final folders = container.read(subFoldersProvider("f-2")).requireValue;
    expect(folders.map((f) => f.id).toList(), ["f-2a"]);
  });

  test("folderByTypeProvider returns the archive folder after refresh", () async {
    final remote = FakeFoldersRemoteSource();
    remote.folders = [testFolder("f-1"), testFolder("f-archive", folderType: "archive")];

    final container = ProviderContainer.test(
      overrides: [
        foldersLocalSourceProvider.overrideWithValue(InMemoryFoldersLocalSource()),
        foldersRemoteSourceProvider.overrideWithValue(remote),
      ],
    );

    container.listen(folderByTypeProvider("archive"), (previous, next) {});
    await container.read(foldersRepositoryProvider).refresh();
    await pumpEventQueue();

    final folder = container.read(folderByTypeProvider("archive")).requireValue;
    expect(folder?.id, "f-archive");
  });

  test("initialFoldersRefreshProvider downloads folders into the local database", () async {
    final remote = FakeFoldersRemoteSource();
    remote.folders = [testFolder("f-1"), testFolder("f-2", parentLocalId: "f-1")];
    final local = InMemoryFoldersLocalSource();

    final container = ProviderContainer.test(
      overrides: [
        foldersLocalSourceProvider.overrideWithValue(local),
        foldersRemoteSourceProvider.overrideWithValue(remote),
      ],
    );

    await container.read(initialFoldersRefreshProvider.future);

    final folders = await local.readAll();
    expect(folders.map((f) => f.localId).toList(), ["f-1", "f-2"]);
  });
}
