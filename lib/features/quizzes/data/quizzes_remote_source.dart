import "models/local_quiz_models.dart";

abstract interface class QuizzesRemoteSource {
  Future<List<LocalQuizMeta>> fetchAll();
}
