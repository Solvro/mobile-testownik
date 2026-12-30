import "package:hooks_riverpod/hooks_riverpod.dart";

import "../../../core/network/api_client_provider.dart";
import "../domain/quiz.dart";
import "../domain/quizzes_repository.dart";
import "api_quizzes_remote_source.dart";
import "cached_quizzes_repository.dart";
import "quizzes_local_source_providers.dart";
import "quizzes_remote_source.dart";

final quizzesRemoteSourceProvider = Provider<QuizzesRemoteSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ApiQuizzesRemoteSource(apiClient);
});

final quizzesRepositoryProvider = Provider<QuizzesRepository>((ref) {
  final quizMetaLocalSource = ref.watch(quizMetaLocalSourceProvider);
  final quizzesRemoteSource = ref.watch(quizzesRemoteSourceProvider);

  return CachedQuizzesRepository(quizMetaLocalSource, quizzesRemoteSource);
});

final quizzesWithoutFolderProvider = StreamProvider<List<Quiz>>((ref) {
  final quizzesRepo = ref.watch(quizzesRepositoryProvider);

  return quizzesRepo.watchQuizzesWithoutFolder();
});

final recentQuizzesProvider = StreamProvider<List<Quiz>>((ref) {
  final quizzesRepo = ref.watch(quizzesRepositoryProvider);

  return quizzesRepo.watchRecent();
});

final quizzesInFolderProvider = StreamProvider.autoDispose.family<List<Quiz>, String>((ref, folderId) {
  final quizzesRepo = ref.watch(quizzesRepositoryProvider);

  return quizzesRepo.watchQuizzesInFolder(folderId);
});

final initialQuizzesRefreshProvider = FutureProvider<void>(retry: (_, _) => null, (ref) async {
  await ref.watch(quizzesRepositoryProvider).refresh();
});
