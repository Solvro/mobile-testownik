import "package:objectbox/objectbox.dart";

import "answer_entity.dart";
import "quiz_entity.dart";

@Entity()
class QuestionEntity {
  @Id()
  int id;
  @Unique()
  String serverId;
  int order;
  String text;
  String? imageUrl;
  String? localImagePath;
  String? explanation;
  String type;
  bool isMarkdownEnabled;

  QuestionEntity({
    this.id = 0,
    required this.serverId,
    required this.order,
    required this.text,
    this.imageUrl,
    this.localImagePath,
    this.explanation,
    required this.type,
    this.isMarkdownEnabled = false,
  });

  final quiz = ToOne<QuizEntity>();
  @Backlink("question")
  final answers = ToMany<AnswerEntity>();
}
