import "folder.dart";

abstract interface class FoldersRepository {
  Stream<List<Folder>> watchRootFolders();
  Stream<Folder?> watchFolder(String folderId);
  Future<void> refresh();
  Stream<List<Folder>> watchSubFolders(String folderId);
  Stream<Folder?> watchFolderByType(String folderType);
}
