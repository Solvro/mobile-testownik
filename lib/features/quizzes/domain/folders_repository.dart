import "folder.dart";

abstract interface class FoldersRepository {
  Stream<List<Folder>> watchRootFolders();
  Stream<Folder?> watchFolder(String folderId);
  Future<void> refresh();
}
