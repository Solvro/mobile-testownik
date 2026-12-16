import "package:objectbox/objectbox.dart";

@Entity()
class FolderEntity {
  @Id()
  int id;

  @Unique()
  String localId;
  @Unique()
  String? serverId;
  String name;
  @Index()
  String? parentLocalId;
  @Index()
  String? parentServerId;
  int quizzesCount;
  String folderType;
  @Property(type: PropertyType.date)
  DateTime createdAt;
  int syncStatus; // 0 - synchronized, 1 - to create, 2 - to update, 3 - to delete

  FolderEntity({
    this.id = 0,
    required this.localId,
    this.serverId,
    required this.name,
    this.parentLocalId,
    this.parentServerId,
    this.quizzesCount = 0,
    this.folderType = "regular",
    required this.createdAt,
    required this.syncStatus,
  });
}
