import "package:freezed_annotation/freezed_annotation.dart" show immutable;

enum StudyMode { quiz, flashcards }

@immutable
final class StudySettings {
  const StudySettings({
    this.randomOrder = true,
    this.repeatWrongAnswers = true,
    this.initialRepetitions = 1,
    this.wrongAnswerRepetitions = 1,
    this.maxQuestionRepetitions,
  }) : assert(initialRepetitions >= 1, "initialRepetitions must be at least 1"),
       assert(wrongAnswerRepetitions >= 0, "wrongAnswerRepetitions must be non-negative"),
       assert(
         maxQuestionRepetitions == null || maxQuestionRepetitions >= 1,
         "maxQuestionRepetitions must be at least 1",
       );

  static const defaults = StudySettings();
  static const _unset = Object();

  final bool randomOrder;
  final bool repeatWrongAnswers;
  final int initialRepetitions;
  final int wrongAnswerRepetitions;
  final int? maxQuestionRepetitions;

  StudySettings copyWith({
    bool? randomOrder,
    bool? repeatWrongAnswers,
    int? initialRepetitions,
    int? wrongAnswerRepetitions,
    Object? maxQuestionRepetitions = _unset,
  }) {
    return StudySettings(
      randomOrder: randomOrder ?? this.randomOrder,
      repeatWrongAnswers: repeatWrongAnswers ?? this.repeatWrongAnswers,
      initialRepetitions: initialRepetitions ?? this.initialRepetitions,
      wrongAnswerRepetitions: wrongAnswerRepetitions ?? this.wrongAnswerRepetitions,
      maxQuestionRepetitions: identical(maxQuestionRepetitions, _unset)
          ? this.maxQuestionRepetitions
          : maxQuestionRepetitions as int?,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is StudySettings &&
        other.randomOrder == randomOrder &&
        other.repeatWrongAnswers == repeatWrongAnswers &&
        other.initialRepetitions == initialRepetitions &&
        other.wrongAnswerRepetitions == wrongAnswerRepetitions &&
        other.maxQuestionRepetitions == maxQuestionRepetitions;
  }

  @override
  int get hashCode =>
      Object.hash(randomOrder, repeatWrongAnswers, initialRepetitions, wrongAnswerRepetitions, maxQuestionRepetitions);
}
