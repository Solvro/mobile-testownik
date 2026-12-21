import "dart:async";

import "folders_local_source.dart";
import "models/local_quiz_models.dart";
import "src/watch_changes.dart";

final class InMemoryFoldersLocalSource implements FoldersLocalSource {
  final _changes = StreamController<void>.broadcast();
  Map<String, LocalFolder> _folders = {};

  List<LocalFolder> _snapshot() => List.unmodifiable(_folders.values);

  /// Mirrors the unique `serverId` constraint of `FolderEntity`.
  static void _checkUniqueServerIds(Iterable<LocalFolder> folders) {
    final seen = <String>{};
    for (final folder in folders) {
      final serverId = folder.serverId;
      if (serverId != null && !seen.add(serverId)) {
        throw StateError("Duplicate folder serverId: $serverId");
      }
    }
  }

  @override
  Future<void> delete(String localId) async {
    if (_folders.remove(localId) != null) _changes.add(null);
  }

  @override
  Future<List<LocalFolder>> readAll() async => _snapshot();

  @override
  Future<LocalFolder?> readByLocalId(String localId) async => _folders[localId];

  @override
  Future<void> upsert(LocalFolder folder) => upsertAll([folder]);

  @override
  Future<void> upsertAll(List<LocalFolder> folders) async {
    // Work on a copy, so a failed write leaves the previous state untouched.
    final updated = {..._folders, for (final folder in folders) folder.localId: folder};
    _checkUniqueServerIds(updated.values);
    _folders = updated;
    _changes.add(null);
  }

  @override
  Stream<List<LocalFolder>> watchAll() => watchChanges(_changes.stream, _snapshot);

  Future<void> dispose() => _changes.close();

  @override
  Future<void> replaceAll(List<LocalFolder> folders) async {
    final updated = {for (final folder in folders) folder.localId: folder};
    _checkUniqueServerIds(updated.values);
    _folders = updated;
    _changes.add(null);
  }
}
