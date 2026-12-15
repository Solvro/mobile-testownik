import "package:flutter_test/flutter_test.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:mobile_testownik/features/quizzes/domain/entities/quiz.dart";
import "package:mobile_testownik/features/quizzes/domain/entities/quiz_folder.dart";
import "package:mobile_testownik/features/quizzes/domain/repositories/quizzes_repository.dart";
import "package:mobile_testownik/features/quizzes/presentation/providers/quizzes_provider.dart";

void main() {
  test("quizzes provider reads its repository stream override", () async {
    const quiz = Quiz(id: "offline-quiz", title: "Test lokalny", meta: "3 pytania");
    final container = ProviderContainer(
      overrides: [
        quizzesRepositoryProvider.overrideWithValue(const _TestQuizzesRepository([quiz])),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(quizzesProvider, (_, _) {}, fireImmediately: true);
    addTearDown(subscription.close);

    final quizzes = await container.read(quizzesProvider.future);

    expect(quizzes, [quiz]);
  });
}

class _TestQuizzesRepository implements QuizzesRepository {
  const _TestQuizzesRepository(this.quizzes);

  final List<Quiz> quizzes;

  @override
  Stream<List<Quiz>> watchQuizzes() => Stream.value(quizzes);

  @override
  Stream<List<QuizFolder>> watchFolders() => Stream.value(const []);

  @override
  Stream<List<Quiz>> watchFolderQuizzes(String folderId) => Stream.value(const []);
}
