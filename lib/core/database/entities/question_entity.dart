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

  /// Stores the API's resolved image URI (covering both external `image_url`
  /// and `/api/upload/` images), not raw `image_url` alone.
  String? imageUrl;
  String? localImagePath;
  String? explanation;
  String type;
  String? openMatching;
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
    this.openMatching,
    this.isMarkdownEnabled = false,
  });

  final quiz = ToOne<QuizEntity>();
  @Backlink("question")
  final answers = ToMany<AnswerEntity>();
}
