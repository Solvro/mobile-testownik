import "../domain/folder.dart";
import "../domain/folders_repository.dart";
import "folders_local_source.dart";
import "folders_remote_source.dart";
import "models/local_quiz_models.dart";

final class CachedFoldersRepository implements FoldersRepository {
  final FoldersRemoteSource _foldersRemoteSource;
  final FoldersLocalSource _foldersLocalSource;

  CachedFoldersRepository(this._foldersLocalSource, this._foldersRemoteSource);

  @override
  Future<void> refresh() async {
    final folders = await _foldersRemoteSource.fetchAll();
    await _foldersLocalSource.replaceAll(folders);
  }

  @override
  Stream<Folder?> watchFolder(String folderId) {
    return _foldersLocalSource.watchAll().map((allFolders) => _selectFolder(allFolders, folderId));
  }

  Folder? _selectFolder(List<LocalFolder> allFolders, String folderId) {
    final LocalFolder? folder = allFolders.where((f) => f.localId == folderId).firstOrNull;

    if (folder == null) {
      return null;
    }
    return _toFolder(folder, allFolders);
  }

  @override
  Stream<List<Folder>> watchRootFolders() {
    return _foldersLocalSource.watchAll().map(_selectRootFolders);
  }

  List<Folder> _selectRootFolders(List<LocalFolder> allFolders) {
    final LocalFolder? root = allFolders.where((f) => f.parentLocalId == null).firstOrNull;

    if (root == null) {
      return [];
    }
    return allFolders
        .where((f) => f.parentLocalId == root.localId)
        .where((f) => f.folderType == "regular")
        .map((f) => _toFolder(f, allFolders))
        .toList();
  }

  Folder _toFolder(LocalFolder localFolder, List<LocalFolder> allFolders) {
    return Folder(
      id: localFolder.localId,
      name: localFolder.name,
      folderType: localFolder.folderType,
      subfoldersCount: allFolders.where((f) => f.parentLocalId == localFolder.localId).length,
      quizzesCount: localFolder.quizzesCount,
    );
  }

  @override
  Stream<List<Folder>> watchSubFolders(String parentFolderId) {
    return _foldersLocalSource.watchAll().map((allFolders) => _selectSubFolders(allFolders, parentFolderId));
  }

  List<Folder> _selectSubFolders(List<LocalFolder> allFolders, String parentFolderId) {
    return allFolders.where((f) => f.parentLocalId == parentFolderId).map((f) => _toFolder(f, allFolders)).toList();
  }

  @override
  Stream<Folder?> watchFolderByType(String folderType) {
    return _foldersLocalSource.watchAll().map((allFolders) => _selectFolderByType(allFolders, folderType));
  }

  Folder? _selectFolderByType(List<LocalFolder> allFolders, String folderType) {
    final folder = allFolders.where((f) => f.folderType == folderType).firstOrNull;

    if (folder == null) {
      return null;
    }

    return _toFolder(folder, allFolders);
  }
}
