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
  DateTime? archivedAt;
  @Property(type: PropertyType.date)
  DateTime? deletedAt;
  @Property(type: PropertyType.date)
  DateTime? lastUsedAt;
  bool canEdit;
  bool isAnonymous;
  int? questionCount;
  double? averageRating;
  int? reviewCount;
  int? userRating;
  @Property(type: PropertyType.date)
  DateTime? downloadedAt;
  @Property(type: PropertyType.date)
  DateTime? lastStudiedAt;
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
    this.archivedAt,
    this.deletedAt,
    this.lastUsedAt,
    this.canEdit = false,
    this.isAnonymous = false,
    this.questionCount,
    this.averageRating,
    this.reviewCount,
    this.userRating,
    this.downloadedAt,
    this.lastStudiedAt,
    this.updatedAt,
    this.lastSyncedAt,
  });

  @Backlink("quiz")
  final questions = ToMany<QuestionEntity>();
}
