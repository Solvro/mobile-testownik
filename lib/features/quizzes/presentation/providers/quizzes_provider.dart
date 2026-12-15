import "package:hooks_riverpod/hooks_riverpod.dart";

import "../../data/repositories/fake_quizzes_repository.dart";
import "../../domain/entities/quiz.dart";
import "../../domain/entities/quiz_folder.dart";
import "../../domain/repositories/quizzes_repository.dart";

final quizzesRepositoryProvider = Provider<QuizzesRepository>((ref) => const FakeQuizzesRepository());

final quizzesProvider = StreamProvider<List<Quiz>>((ref) => ref.watch(quizzesRepositoryProvider).watchQuizzes());

final quizFoldersProvider = StreamProvider<List<QuizFolder>>(
  (ref) => ref.watch(quizzesRepositoryProvider).watchFolders(),
);

final folderQuizzesProvider = StreamProvider.family<List<Quiz>, String>(
  (ref, folderId) => ref.watch(quizzesRepositoryProvider).watchFolderQuizzes(folderId),
);
