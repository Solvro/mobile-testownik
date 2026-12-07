import "package:objectbox/objectbox.dart";

import "question_entity.dart";

@Entity()
class AnswerEntity {
  @Id()
  int id;
  @Unique()
  String serverId;
  int order;
  String text;

  /// Stores the API's resolved image URI (covering both external `image_url`
  /// and `/api/upload/` images), not raw `image_url` alone.
  String? imageUrl;
  String? localImagePath;
  bool isCorrect;
  final question = ToOne<QuestionEntity>();

  AnswerEntity({
    this.id = 0,
    required this.serverId,
    required this.order,
    required this.text,
    this.imageUrl,
    this.localImagePath,
    required this.isCorrect,
  });
}
