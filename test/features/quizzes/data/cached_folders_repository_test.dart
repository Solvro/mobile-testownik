import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/core/network/api_failure.dart";
import "package:mobile_testownik/features/quizzes/data/cached_folders_repository.dart";
import "package:mobile_testownik/features/quizzes/data/folders_remote_source.dart";
import "package:mobile_testownik/features/quizzes/data/in_memory_folders_local_source.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";

import "local_sources_contract.dart";

class FakeFoldersRemoteSource implements FoldersRemoteSource {
  List<LocalFolder> folders = [];
  ApiFailure? error;

  @override
  Future<List<LocalFolder>> fetchAll() async {
    if (error != null) {
      throw error!;
    }
    return folders;
  }
}

void main() {
  test("refresh removes folders deleted on the server", () async {
    final remote = FakeFoldersRemoteSource();
    final local = InMemoryFoldersLocalSource();
    final repository = CachedFoldersRepository(local, remote);

    await local.upsertAll([testFolder("f-1"), testFolder("f-2")]);
    remote.folders = [testFolder("f-1")];

    await repository.refresh();

    expect((await local.readAll()).map((f) => f.localId).toList(), ["f-1"]);
  });

  test("refresh keeps local folders when offline", () async {
    final remote = FakeFoldersRemoteSource();
    final local = InMemoryFoldersLocalSource();
    final repository = CachedFoldersRepository(local, remote);

    await local.upsertAll([testFolder("f-1"), testFolder("f-2")]);
    remote.folders = [testFolder("f-1")];
    remote.error = const OfflineFailure();

    await expectLater(repository.refresh(), throwsA(isA<OfflineFailure>()));
    expect((await local.readAll()).map((f) => f.localId).toList(), ["f-1", "f-2"]);
  });

  test("watchRootFolders returns only regular folders from the root", () async {
    final remote = FakeFoldersRemoteSource();
    final local = InMemoryFoldersLocalSource();
    final repository = CachedFoldersRepository(local, remote);

    await local.upsertAll([
      testFolder("f-1"),
      testFolder("f-2", parentLocalId: "f-1"),
      testFolder("f-3", parentLocalId: "f-2"),
      testFolder("f-4", parentLocalId: "f-1", folderType: "archive"),
      testFolder("f-5", parentLocalId: "f-1"),
    ]);

    final folders = await repository.watchRootFolders().first;
    expect(folders.map((f) => f.id).toList(), ["f-2", "f-5"]);
    expect(folders.first.subfoldersCount, 1);
  });

  test("watchFolder returns null for a missing folder", () async {
    final remote = FakeFoldersRemoteSource();
    final local = InMemoryFoldersLocalSource();
    final repository = CachedFoldersRepository(local, remote);

    final folder = await repository.watchFolder("missing").first;
    expect(folder, null);
  });

  test("watchSubFolders returns direct subfolders of the given folder", () async {
    final remote = FakeFoldersRemoteSource();
    final local = InMemoryFoldersLocalSource();
    final repository = CachedFoldersRepository(local, remote);

    await local.upsertAll([
      testFolder("f-1"),
      testFolder("f-2", parentLocalId: "f-1"),
      testFolder("f-2a", parentLocalId: "f-2"),
      testFolder("f-2b", parentLocalId: "f-2"),
      testFolder("f-2c", parentLocalId: "f-2", folderType: "archive"),
      testFolder("f-3", parentLocalId: "f-1"),
      testFolder("f-2ba", parentLocalId: "f-2b"),
    ]);

    final folders = await repository.watchSubFolders("f-2").first;
    expect(folders.map((f) => f.id).toList(), ["f-2a", "f-2b", "f-2c"]);
  });

  test("watchFolderByType returns archive id", () async {
    final remote = FakeFoldersRemoteSource();
    final local = InMemoryFoldersLocalSource();
    final repository = CachedFoldersRepository(local, remote);

    await local.upsertAll([
      testFolder("f-1"),
      testFolder("f-2", parentLocalId: "f-1"),
      testFolder("f-3", parentLocalId: "f-1"),
      testFolder("f-4", parentLocalId: "f-1", folderType: "archive"),
      testFolder("f-5", parentLocalId: "f-1"),
    ]);

    final folder = await repository.watchFolderByType("archive").first;
    expect(folder?.id, "f-4");
  });

  test("watchFolderByType returns null when there is no folder of the given type", () async {
    final remote = FakeFoldersRemoteSource();
    final local = InMemoryFoldersLocalSource();
    final repository = CachedFoldersRepository(local, remote);

    await local.upsertAll([
      testFolder("f-1"),
      testFolder("f-2", parentLocalId: "f-1"),
      testFolder("f-3", parentLocalId: "f-1"),
      testFolder("f-4", parentLocalId: "f-1", folderType: "archive"),
      testFolder("f-5", parentLocalId: "f-1"),
    ]);

    final folder = await repository.watchFolderByType("trash").first;
    expect(folder, isNull);
  });
}
