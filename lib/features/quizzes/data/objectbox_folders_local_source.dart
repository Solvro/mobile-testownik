import "../../../core/database/entities/folder_entity.dart";
import "../../../core/database/objectbox_store.dart";
import "../../../objectbox.g.dart";
import "folders_local_source.dart";
import "models/local_quiz_models.dart";

final class ObjectBoxFoldersLocalSource implements FoldersLocalSource {
  final ObjectBoxStore _store;

  ObjectBoxFoldersLocalSource(this._store);

  LocalFolder _toDomain(FolderEntity entity) {
    return LocalFolder(
      localId: entity.localId,
      serverId: entity.serverId,
      name: entity.name,
      parentLocalId: entity.parentLocalId,
      parentServerId: entity.parentServerId,
      quizzesCount: entity.quizzesCount,
      folderType: entity.folderType,
      createdAt: entity.createdAt,
      syncStatus: entity.syncStatus,
    );
  }

  FolderEntity _toEntity(LocalFolder folder, {int id = 0}) {
    return FolderEntity(
      id: id,
      localId: folder.localId,
      serverId: folder.serverId,
      name: folder.name,
      parentLocalId: folder.parentLocalId,
      parentServerId: folder.parentServerId,
      quizzesCount: folder.quizzesCount,
      folderType: folder.folderType,
      createdAt: folder.createdAt,
      syncStatus: folder.syncStatus,
    );
  }

  FolderEntity? _findByLocalId(String localId) {
    final query = _store.folders.query(FolderEntity_.localId.equals(localId)).build();
    try {
      return query.findFirst();
    } finally {
      query.close();
    }
  }

  @override
  Future<void> delete(String localId) async {
    _store.store.runInTransaction(TxMode.write, () {
      final existing = _findByLocalId(localId);
      if (existing != null) {
        _store.folders.remove(existing.id);
      }
    });
  }

  @override
  Future<List<LocalFolder>> readAll() async {
    return _store.folders.getAll().map(_toDomain).toList();
  }

  @override
  Future<LocalFolder?> readByLocalId(String localId) async {
    final entity = _findByLocalId(localId);
    if (entity == null) {
      return null;
    }
    return _toDomain(entity);
  }

  @override
  Future<void> upsert(LocalFolder folder) async {
    _store.store.runInTransaction(TxMode.write, () {
      final existing = _findByLocalId(folder.localId);
      _store.folders.put(_toEntity(folder, id: existing?.id ?? 0));
    });
  }

  @override
  Future<void> upsertAll(List<LocalFolder> folders) async {
    _store.store.runInTransaction(TxMode.write, () {
      for (final folder in folders) {
        final existing = _findByLocalId(folder.localId);
        _store.folders.put(_toEntity(folder, id: existing?.id ?? 0));
      }
    });
  }

  @override
  Stream<List<LocalFolder>> watchAll() {
    return _store.folders.query().watch(triggerImmediately: true).map((query) => query.find().map(_toDomain).toList());
  }

  @override
  Future<void> replaceAll(List<LocalFolder> folders) async {
    _store.store.runInTransaction(TxMode.write, () {
      _store.folders.removeAll();
      for (final folder in folders) {
        _store.folders.put(_toEntity(folder));
      }
    });
  }
}
