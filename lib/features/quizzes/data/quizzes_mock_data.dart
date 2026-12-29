// MOCK DATA
class MockRecentQuiz {
  const MockRecentQuiz({
    required this.title,
    required this.subtitle,
    required this.masteredPercent,
    required this.isPrimaryFeatured,
  });

  final String title;
  final String subtitle;
  final int masteredPercent;
  final bool isPrimaryFeatured;
}

// MOCK DATA
class MockQuizRow {
  const MockQuizRow({required this.title, required this.meta, required this.sheetMeta, this.progressPercent});

  final String title;
  final String meta;
  final String sheetMeta;
  final int? progressPercent;
}

// MOCK DATA
abstract final class QuizzesMockData {
  // MOCK DATA
  static const recentQuizzes = <MockRecentQuiz>[
    MockRecentQuiz(
      title: "Analiza matematyczna – kolokwium 1",
      subtitle: "48 pytań · 2 godz. temu",
      masteredPercent: 62,
      isPrimaryFeatured: true,
    ),
    MockRecentQuiz(
      title: "Paradygmaty programowania – wykład",
      subtitle: "120 pytań · wczoraj",
      masteredPercent: 24,
      isPrimaryFeatured: false,
    ),
  ];

  // MOCK DATA
  static const otherQuizzes = <MockQuizRow>[
    MockQuizRow(
      title: "Fizyka 1 – egzamin",
      meta: "64 pytania · 3 dni temu",
      sheetMeta: "64 pytania · 3 dni temu · 12% opanowane",
    ),
    MockQuizRow(
      title: "Algebra liniowa – definicje",
      meta: "36 pytań · tydzień temu",
      sheetMeta: "36 pytań · tydzień temu · 80% opanowane",
    ),
    MockQuizRow(
      title: "Logika i teoria mnogości",
      meta: "52 pytania · 2 tyg. temu",
      sheetMeta: "52 pytania · 2 tyg. temu · 41% opanowane",
    ),
    MockQuizRow(
      title: "Język angielski B2 – słówka",
      meta: "210 pytań · miesiąc temu",
      sheetMeta: "210 pytań · miesiąc temu · 55% opanowane",
    ),
  ];
}
