import "package:objectbox/objectbox.dart";

import "question_entity.dart";

@Entity()
class QuizEntity {
  @Id()
  int id;
  @Unique()
  String serverId;
  String title;
  String? description;
  String? creatorName;
  @Index()
  String? folderLocalId;
  int version;
  int? downloadedVersion;
  bool isDownloaded;
  @Property(type: PropertyType.date)
  DateTime? updatedAt;
  @Property(type: PropertyType.date)
  DateTime? lastSyncedAt;

  QuizEntity({
    this.id = 0,
    required this.serverId,
    required this.title,
    this.description,
    this.creatorName,
    this.folderLocalId,
    required this.version,
    this.downloadedVersion,
    this.isDownloaded = false,
    this.lastSyncedAt,
    this.updatedAt,
  });

  @Backlink("quiz")
  final questions = ToMany<QuestionEntity>();
}
