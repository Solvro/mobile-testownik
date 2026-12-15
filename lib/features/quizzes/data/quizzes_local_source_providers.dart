import "package:hooks_riverpod/hooks_riverpod.dart";

import "../../../core/database/database_providers.dart";
import "folders_local_source.dart";
import "objectbox_folders_local_source.dart";
import "objectbox_quiz_meta_local_source.dart";
import "objectbox_quizzes_local_source.dart";
import "quiz_meta_local_source.dart";
import "quizzes_local_source.dart";

final foldersLocalSourceProvider = Provider<FoldersLocalSource>((ref) {
  final store = ref.watch(objectBoxStoreProvider);
  return ObjectBoxFoldersLocalSource(store);
});

final quizMetaLocalSourceProvider = Provider<QuizMetaLocalSource>((ref) {
  final store = ref.watch(objectBoxStoreProvider);
  return ObjectBoxQuizMetaLocalSource(store);
});

final quizzesLocalSourceProvider = Provider<QuizzesLocalSource>((ref) {
  final store = ref.watch(objectBoxStoreProvider);
  return ObjectBoxQuizzesLocalSource(store);
});
