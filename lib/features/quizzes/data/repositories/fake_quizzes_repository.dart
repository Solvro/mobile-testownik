import "../../domain/entities/quiz.dart";
import "../../domain/entities/quiz_folder.dart";
import "../../domain/repositories/quizzes_repository.dart";
import "../quizzes_mock_data.dart";

class FakeQuizzesRepository implements QuizzesRepository {
  const FakeQuizzesRepository();

  @override
  Stream<List<Quiz>> watchQuizzes() {
    final recent = QuizzesMockData.recentQuizzes.indexed.map((entry) {
      final (index, mock) = entry;
      return Quiz(
        id: "recent-$index",
        title: mock.title,
        subtitle: mock.subtitle,
        masteredPercent: mock.masteredPercent,
        isRecent: true,
        isPrimaryFeatured: mock.isPrimaryFeatured,
      );
    });
    final other = QuizzesMockData.otherQuizzes.indexed.map((entry) {
      final (index, mock) = entry;
      return Quiz(id: "quiz-$index", title: mock.title, meta: mock.meta, sheetMeta: mock.sheetMeta);
    });

    return Stream.value([...recent, ...other]);
  }

  @override
  Stream<List<QuizFolder>> watchFolders() => Stream.value(
    QuizzesMockData.folders.indexed.map((entry) {
      final (index, mock) = entry;
      return QuizFolder(
        id: "folder-$index",
        name: mock.name,
        quizCountLabel: mock.quizCountLabel,
        detailsMeta: mock.detailsMeta,
      );
    }).toList(),
  );

  @override
  Stream<List<Quiz>> watchFolderQuizzes(String folderId) => Stream.value(
    QuizzesMockData.folderQuizzes.indexed.map((entry) {
      final (index, mock) = entry;
      return Quiz(
        id: "$folderId-quiz-$index",
        title: mock.title,
        meta: mock.meta,
        sheetMeta: mock.sheetMeta,
        progressPercent: mock.progressPercent,
      );
    }).toList(),
  );
}
