import "package:mobile_testownik/features/study/domain/study_quiz.dart";
import "package:mobile_testownik/features/study/domain/study_session_models.dart";

final class FakeMonotonicClock implements MonotonicClock {
  var _elapsed = Duration.zero;

  @override
  Duration get elapsed => _elapsed;

  void advance(Duration delta) {
    _elapsed += delta;
  }
}

StudyQuestion buildSingleChoiceQuestion(String id, {int answerCount = 4, int correctIndex = 0}) {
  return StudyQuestion(
    id: id,
    text: "Question $id",
    answers: <StudyAnswer>[
      for (var i = 0; i < answerCount; i++) StudyAnswer(id: "$id-a$i", text: "Answer $i", isCorrect: i == correctIndex),
    ],
  );
}

StudyQuestion buildMultiChoiceQuestion(String id) {
  return StudyQuestion(
    id: id,
    text: "Multi question $id",
    type: StudyQuestionType.multipleChoice,
    answers: <StudyAnswer>[
      StudyAnswer(id: "$id-a0", text: "Correct 1", isCorrect: true),
      StudyAnswer(id: "$id-a1", text: "Wrong 1", isCorrect: false),
      StudyAnswer(id: "$id-a2", text: "Correct 2", isCorrect: true),
      StudyAnswer(id: "$id-a3", text: "Wrong 2", isCorrect: false),
    ],
  );
}

StudyQuestion buildZeroCorrectMultiChoiceQuestion(String id) {
  return StudyQuestion(
    id: id,
    text: "None correct multi question $id",
    type: StudyQuestionType.multipleChoice,
    answers: <StudyAnswer>[
      StudyAnswer(id: "$id-a0", text: "Wrong 1", isCorrect: false),
      StudyAnswer(id: "$id-a1", text: "Wrong 2", isCorrect: false),
      StudyAnswer(id: "$id-a2", text: "Wrong 3", isCorrect: false),
    ],
  );
}

StudyQuestion buildTrueFalseQuestion(String id, {bool isTrueCorrect = true}) {
  return StudyQuestion(
    id: id,
    text: "True/false question $id",
    type: StudyQuestionType.trueFalse,
    answers: <StudyAnswer>[
      StudyAnswer(id: "$id-true", text: "Prawda", isCorrect: isTrueCorrect),
      StudyAnswer(id: "$id-false", text: "Fałsz", isCorrect: !isTrueCorrect),
    ],
  );
}

StudyQuiz buildStudyQuiz({
  String id = "quiz-1",
  String title = "Analiza matematyczna",
  int version = 2,
  List<StudyQuestion>? questions,
}) {
  return StudyQuiz(
    id: id,
    title: title,
    version: version,
    questions:
        questions ??
        <StudyQuestion>[
          buildSingleChoiceQuestion("q1"),
          buildMultiChoiceQuestion("q2"),
          buildSingleChoiceQuestion("q3"),
        ],
  );
}
