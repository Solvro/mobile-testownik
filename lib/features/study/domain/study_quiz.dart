import "package:freezed_annotation/freezed_annotation.dart" show DeepCollectionEquality, immutable;

const _collectionEquality = DeepCollectionEquality();

enum StudyQuestionType { singleChoice, multipleChoice, trueFalse, open }

enum StudyOpenMatching { exact, similar }

@immutable
final class StudyAnswer {
  const StudyAnswer({
    required this.id,
    required this.text,
    required this.isCorrect,
    this.imageUrl,
    this.localImagePath,
  });

  final String id;
  final String text;
  final bool isCorrect;
  final String? imageUrl;
  final String? localImagePath;

  @override
  bool operator ==(Object other) {
    return other is StudyAnswer &&
        other.id == id &&
        other.text == text &&
        other.isCorrect == isCorrect &&
        other.imageUrl == imageUrl &&
        other.localImagePath == localImagePath;
  }

  @override
  int get hashCode => Object.hash(id, text, isCorrect, imageUrl, localImagePath);
}

@immutable
final class StudyQuestion {
  const StudyQuestion({
    required this.id,
    required this.text,
    required this.answers,
    StudyQuestionType? type,
    this.openMatching,
    this.explanation,
    this.imageUrl,
    this.localImagePath,
    this.isMarkdownEnabled = false,
  }) : _type = type;

  final String id;
  final String text;
  final List<StudyAnswer> answers;
  final StudyQuestionType? _type;
  final StudyOpenMatching? openMatching;
  final String? explanation;
  final String? imageUrl;
  final String? localImagePath;
  final bool isMarkdownEnabled;

  StudyQuestionType get type {
    return _type ??
        (answers.where((answer) => answer.isCorrect).length > 1
            ? StudyQuestionType.multipleChoice
            : StudyQuestionType.singleChoice);
  }

  bool get isMultipleChoice => type == StudyQuestionType.multipleChoice;

  List<StudyAnswer> get correctAnswers => answers.where((answer) => answer.isCorrect).toList(growable: false);

  StudyQuestion withAnswers(List<StudyAnswer> orderedAnswers) {
    return StudyQuestion(
      id: id,
      text: text,
      answers: List<StudyAnswer>.unmodifiable(orderedAnswers),
      type: _type,
      openMatching: openMatching,
      explanation: explanation,
      imageUrl: imageUrl,
      localImagePath: localImagePath,
      isMarkdownEnabled: isMarkdownEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StudyQuestion &&
        other.id == id &&
        other.text == text &&
        _collectionEquality.equals(other.answers, answers) &&
        other._type == _type &&
        other.openMatching == openMatching &&
        other.explanation == explanation &&
        other.imageUrl == imageUrl &&
        other.localImagePath == localImagePath &&
        other.isMarkdownEnabled == isMarkdownEnabled;
  }

  @override
  int get hashCode => Object.hash(
    id,
    text,
    _collectionEquality.hash(answers),
    _type,
    openMatching,
    explanation,
    imageUrl,
    localImagePath,
    isMarkdownEnabled,
  );
}

@immutable
final class StudyQuiz {
  const StudyQuiz({required this.id, required this.title, required this.questions, this.version = 1});

  final String id;
  final String title;
  final List<StudyQuestion> questions;
  final int version;

  @override
  bool operator ==(Object other) {
    return other is StudyQuiz &&
        other.id == id &&
        other.title == title &&
        other.version == version &&
        _collectionEquality.equals(other.questions, questions);
  }

  @override
  int get hashCode => Object.hash(id, title, version, _collectionEquality.hash(questions));
}

final class StudyQuizNotFoundException implements Exception {
  const StudyQuizNotFoundException(this.quizId);

  final String quizId;

  @override
  String toString() => "StudyQuizNotFoundException: quiz $quizId is not available.";
}
