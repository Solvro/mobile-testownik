import "models/local_quiz_models.dart";

abstract interface class FoldersRemoteSource {
  Future<List<LocalFolder>> fetchAll();
}
