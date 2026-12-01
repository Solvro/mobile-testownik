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
