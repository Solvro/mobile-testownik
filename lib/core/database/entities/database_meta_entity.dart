import "package:objectbox/objectbox.dart";

@Entity()
class DatabaseMetaEntity {
  @Id()
  int id;
  int schemaVersion;
  @Unique()
  String key;

  DatabaseMetaEntity({this.id = 0, required this.schemaVersion, this.key = "schema_meta"});
}
