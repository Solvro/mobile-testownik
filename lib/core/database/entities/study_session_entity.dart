import "package:objectbox/objectbox.dart";

@Entity()
class StudySessionEntity {
  @Id()
  int id;
  String quizServerId;
  String payloadJson;
  @Property(type: PropertyType.date)
  DateTime updatedAt;

  StudySessionEntity({this.id = 0, required this.quizServerId, required this.payloadJson, required this.updatedAt});
}
