import "../../objectbox.g.dart";
import "database_corruption.dart";
import "entities/database_meta_entity.dart";
import "entities/folder_entity.dart";

class DatabaseMigrator {
  static const currentSchemaVersion = 2;
  static const schemaMetaKey = "schema_meta";

  static void migrate(Store store, {DatabaseCorruptionReporter? onCorruptData}) {
    final metaBox = store.box<DatabaseMetaEntity>();
    final query = metaBox.query(DatabaseMetaEntity_.key.equals(schemaMetaKey)).build();
    final DatabaseMetaEntity? meta;
    try {
      meta = query.findFirst();
    } finally {
      query.close();
    }
    // Databases created before versioning have no meta record, so treat them as v1.
    // For a brand new database the migration below is a no-op.
    final schemaVersion = meta?.schemaVersion ?? 1;
    if (schemaVersion == currentSchemaVersion) return;
    if (meta != null && (schemaVersion < 1 || schemaVersion > currentSchemaVersion)) {
      final report = DatabaseCorruptionReport(
        entityType: "DatabaseMetaEntity",
        recordId: meta.key,
        errorType: "invalid_schema_version_$schemaVersion",
      );
      onCorruptData?.call(report);
      throw DatabaseCorruptedException(report);
    }
    store.runInTransaction(TxMode.write, () {
      final folderBox = store.box<FolderEntity>();
      final folders = folderBox.getAll();
      final List<FolderEntity> updatedFolders = [];
      for (final folder in folders) {
        if (folder.folderType.trim().isEmpty) {
          folder.folderType = "regular";
          updatedFolders.add(folder);
        }
      }
      if (updatedFolders.isNotEmpty) {
        folderBox.putMany(updatedFolders);
      }
      final updatedMeta = meta ?? DatabaseMetaEntity(schemaVersion: currentSchemaVersion);
      updatedMeta.schemaVersion = currentSchemaVersion;
      metaBox.put(updatedMeta);
    });
  }
}
