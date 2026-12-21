import "models/local_quiz_models.dart";

abstract interface class FoldersLocalSource {
  Future<List<LocalFolder>> readAll();

  Future<LocalFolder?> readByLocalId(String localId);

  Stream<List<LocalFolder>> watchAll();

  Future<void> upsert(LocalFolder folder);

  Future<void> upsertAll(List<LocalFolder> folders);

  Future<void> delete(String localId);

  Future<void> replaceAll(List<LocalFolder> folders);
}
