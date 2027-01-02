import "dart:math";

import "package:freezed_annotation/freezed_annotation.dart" show DeepCollectionEquality, immutable;

import "study_quiz.dart";
import "study_settings.dart";

const _collectionEquality = DeepCollectionEquality();

@immutable
final class StudyProgress {
  const StudyProgress({
    required this.totalQuestions,
    required this.answeredCount,
    required this.correctCount,
    required this.masteredCount,
    required this.remainingQuestions,
  });

  final int totalQuestions;
  final int answeredCount;
  final int correctCount;
  final int masteredCount;
  final int remainingQuestions;

  int get incorrectCount => answeredCount - correctCount;

  double get masteredRatio => totalQuestions == 0 ? 0 : masteredCount / totalQuestions;

  double get masteredPercentage => masteredRatio * 100;

  @override
  bool operator ==(Object other) {
    return other is StudyProgress &&
        other.totalQuestions == totalQuestions &&
        other.answeredCount == answeredCount &&
        other.correctCount == correctCount &&
        other.masteredCount == masteredCount &&
        other.remainingQuestions == remainingQuestions;
  }

  @override
  int get hashCode => Object.hash(totalQuestions, answeredCount, correctCount, masteredCount, remainingQuestions);
}

@immutable
final class AnswerCheckResult {
  AnswerCheckResult({
    required this.questionId,
    required List<String> selectedAnswerIds,
    required List<String> correctAnswerIds,
    required this.isCorrect,
    required this.nextQuestionId,
  }) : selectedAnswerIds = List<String>.unmodifiable(selectedAnswerIds),
       correctAnswerIds = List<String>.unmodifiable(correctAnswerIds);

  final String questionId;
  final List<String> selectedAnswerIds;
  final List<String> correctAnswerIds;
  final bool isCorrect;
  final String? nextQuestionId;

  @override
  bool operator ==(Object other) {
    return other is AnswerCheckResult &&
        other.questionId == questionId &&
        _collectionEquality.equals(other.selectedAnswerIds, selectedAnswerIds) &&
        _collectionEquality.equals(other.correctAnswerIds, correctAnswerIds) &&
        other.isCorrect == isCorrect &&
        other.nextQuestionId == nextQuestionId;
  }

  @override
  int get hashCode => Object.hash(
    questionId,
    _collectionEquality.hash(selectedAnswerIds),
    _collectionEquality.hash(correctAnswerIds),
    isCorrect,
    nextQuestionId,
  );
}

@immutable
final class StudyAnswerHistoryEntry {
  const StudyAnswerHistoryEntry({required this.questionId, required this.isCorrect});

  final String questionId;
  final bool isCorrect;

  @override
  bool operator ==(Object other) {
    return other is StudyAnswerHistoryEntry && other.questionId == questionId && other.isCorrect == isCorrect;
  }

  @override
  int get hashCode => Object.hash(questionId, isCorrect);
}

@immutable
final class QuizEngineSnapshot {
  QuizEngineSnapshot({
    required List<String> remainingQueue,
    required Map<String, int> remainingRepetitions,
    Map<String, int> attemptsByQuestion = const <String, int>{},
    required Set<String> masteredQuestionIds,
    required this.answeredCount,
    required this.correctCount,
    required this.currentQuestionId,
    List<String> currentAnswerOrder = const <String>[],
  }) : remainingQueue = List<String>.unmodifiable(remainingQueue),
       remainingRepetitions = Map<String, int>.unmodifiable(remainingRepetitions),
       attemptsByQuestion = Map<String, int>.unmodifiable(attemptsByQuestion),
       masteredQuestionIds = Set<String>.unmodifiable(masteredQuestionIds),
       currentAnswerOrder = List<String>.unmodifiable(currentAnswerOrder);

  final List<String> remainingQueue;
  final Map<String, int> remainingRepetitions;
  final Map<String, int> attemptsByQuestion;
  final Set<String> masteredQuestionIds;
  final int answeredCount;
  final int correctCount;
  final String? currentQuestionId;
  final List<String> currentAnswerOrder;

  @override
  bool operator ==(Object other) {
    return other is QuizEngineSnapshot &&
        _collectionEquality.equals(other.remainingQueue, remainingQueue) &&
        _collectionEquality.equals(other.remainingRepetitions, remainingRepetitions) &&
        _collectionEquality.equals(other.attemptsByQuestion, attemptsByQuestion) &&
        _collectionEquality.equals(other.masteredQuestionIds, masteredQuestionIds) &&
        other.answeredCount == answeredCount &&
        other.correctCount == correctCount &&
        other.currentQuestionId == currentQuestionId &&
        _collectionEquality.equals(other.currentAnswerOrder, currentAnswerOrder);
  }

  @override
  int get hashCode => Object.hash(
    _collectionEquality.hash(remainingQueue),
    _collectionEquality.hash(remainingRepetitions),
    _collectionEquality.hash(attemptsByQuestion),
    _collectionEquality.hash(masteredQuestionIds),
    answeredCount,
    correctCount,
    currentQuestionId,
    _collectionEquality.hash(currentAnswerOrder),
  );
}

final class QuizEngine {
  QuizEngine({required this.quiz, this.settings = StudySettings.defaults, int? seed})
    : _random = seed == null ? Random() : Random(seed),
      _questionsById = _indexQuestions(quiz.questions),
      _queue = <String>[],
      _remainingByQuestion = <String, int>{},
      _attemptsByQuestion = <String, int>{},
      _masteredQuestionIds = <String>{} {
    _initializeCounters();
    _populateQueue();
  }

  factory QuizEngine.restore({
    required StudyQuiz quiz,
    required QuizEngineSnapshot snapshot,
    StudySettings settings = StudySettings.defaults,
    int? seed,
  }) {
    return QuizEngine._restored(quiz: quiz, snapshot: snapshot, settings: settings, seed: seed);
  }

  factory QuizEngine.fromHistory({
    required StudyQuiz quiz,
    required Iterable<StudyAnswerHistoryEntry> answers,
    StudySettings settings = StudySettings.defaults,
    String? currentQuestionId,
    int? seed,
  }) {
    return QuizEngine._fromHistory(
      quiz: quiz,
      answers: answers,
      settings: settings,
      currentQuestionId: currentQuestionId,
      seed: seed,
    );
  }

  QuizEngine._restored({
    required this.quiz,
    required QuizEngineSnapshot snapshot,
    required this.settings,
    required int? seed,
  }) : _random = seed == null ? Random() : Random(seed),
       _questionsById = _indexQuestions(quiz.questions),
       _queue = <String>[],
       _remainingByQuestion = <String, int>{},
       _attemptsByQuestion = <String, int>{},
       _masteredQuestionIds = <String>{} {
    _restoreState(snapshot);
  }

  QuizEngine._fromHistory({
    required this.quiz,
    required Iterable<StudyAnswerHistoryEntry> answers,
    required this.settings,
    required String? currentQuestionId,
    required int? seed,
  }) : _random = seed == null ? Random() : Random(seed),
       _questionsById = _indexQuestions(quiz.questions),
       _queue = <String>[],
       _remainingByQuestion = <String, int>{},
       _attemptsByQuestion = <String, int>{},
       _masteredQuestionIds = <String>{} {
    _initializeCounters();
    for (final entry in answers) {
      if (_questionsById.containsKey(entry.questionId)) {
        _applyAnswerCounters(entry.questionId, isCorrect: entry.isCorrect);
      }
    }
    _populateQueue(preferredFirstId: currentQuestionId);
  }

  final StudyQuiz quiz;
  final StudySettings settings;
  final Random _random;
  final Map<String, StudyQuestion> _questionsById;
  final List<String> _queue;
  final Map<String, int> _remainingByQuestion;
  final Map<String, int> _attemptsByQuestion;
  final Set<String> _masteredQuestionIds;

  var _answeredCount = 0;
  var _correctCount = 0;
  String? _currentQuestionId;
  var _currentAnswerOrder = const <String>[];
  StudyQuestion? _currentQuestion;
  var _hasCheckedCurrent = false;

  StudyQuestion? get currentQuestion => _currentQuestion;

  bool get isFinished => _queue.isEmpty;

  StudyProgress get progress {
    return StudyProgress(
      totalQuestions: _questionsById.length,
      answeredCount: _answeredCount,
      correctCount: _correctCount,
      masteredCount: _masteredQuestionIds.length,
      remainingQuestions: _queue.length,
    );
  }

  AnswerCheckResult check(String questionId, Iterable<String> selectedAnswers) {
    final question = _requireQuestion(questionId);
    final selectedIds = _uniqueIds(selectedAnswers);
    final validAnswerIds = <String>{for (final answer in question.answers) answer.id};
    for (final answerId in selectedIds) {
      if (!validAnswerIds.contains(answerId)) {
        throw ArgumentError.value(answerId, "selectedAnswers", "Answer does not belong to question $questionId.");
      }
    }
    final correctIds = _correctAnswerIds(question);
    final isCorrect = _matchesCorrectAnswers(question, selectedIds, correctIds);
    return _recordAnswer(question, selectedAnswerIds: selectedIds, correctAnswerIds: correctIds, isCorrect: isCorrect);
  }

  AnswerCheckResult recordOutcome(String questionId, {required bool isCorrect}) {
    final question = _requireQuestion(questionId);
    return _recordAnswer(
      question,
      selectedAnswerIds: const <String>[],
      correctAnswerIds: _correctAnswerIds(question),
      isCorrect: isCorrect,
    );
  }

  StudyQuestion? nextQuestion() {
    _hasCheckedCurrent = false;
    if (_queue.isEmpty) {
      _currentQuestionId = null;
      _currentAnswerOrder = const <String>[];
      _currentQuestion = null;
      return null;
    }
    _setCurrentQuestion(_queue.first);
    return _currentQuestion;
  }

  QuizEngineSnapshot snapshot() {
    final nextId = _queue.isEmpty ? null : _queue.first;
    final answerOrder = !_hasCheckedCurrent && nextId == _currentQuestionId ? _currentAnswerOrder : const <String>[];
    return QuizEngineSnapshot(
      remainingQueue: _queue,
      remainingRepetitions: _remainingByQuestion,
      attemptsByQuestion: _attemptsByQuestion,
      masteredQuestionIds: _masteredQuestionIds,
      answeredCount: _answeredCount,
      correctCount: _correctCount,
      currentQuestionId: nextId,
      currentAnswerOrder: answerOrder,
    );
  }

  void _initializeCounters() {
    for (final question in quiz.questions) {
      _remainingByQuestion[question.id] = settings.initialRepetitions;
      _attemptsByQuestion[question.id] = 0;
    }
  }

  void _populateQueue({String? preferredFirstId}) {
    for (final question in quiz.questions) {
      if ((_remainingByQuestion[question.id] ?? 0) > 0) {
        _queue.add(question.id);
      }
    }
    if (settings.randomOrder) {
      _queue.shuffle(_random);
    }
    if (preferredFirstId != null && _queue.remove(preferredFirstId)) {
      _queue.insert(0, preferredFirstId);
    }
    if (_queue.isNotEmpty) {
      _setCurrentQuestion(_queue.first);
    }
  }

  void _restoreState(QuizEngineSnapshot snapshot) {
    _answeredCount = max(0, snapshot.answeredCount);
    _correctCount = snapshot.correctCount.clamp(0, _answeredCount);

    for (final question in quiz.questions) {
      final id = question.id;
      final remaining = snapshot.remainingRepetitions[id] ?? 0;
      _remainingByQuestion[id] = max(0, remaining);
      _attemptsByQuestion[id] = max(0, snapshot.attemptsByQuestion[id] ?? 0);
      if (snapshot.masteredQuestionIds.contains(id)) {
        _masteredQuestionIds.add(id);
      }
    }

    final seen = <String>{};
    for (final id in snapshot.remainingQueue) {
      if (_questionsById.containsKey(id) && (_remainingByQuestion[id] ?? 0) > 0 && seen.add(id)) {
        _queue.add(id);
      }
    }

    final currentId = snapshot.currentQuestionId;
    if (currentId != null && _queue.remove(currentId)) {
      _queue.insert(0, currentId);
    }

    if (_queue.isNotEmpty) {
      final activeId = _queue.first;
      final restoredOrder = _validAnswerOrder(activeId, snapshot.currentAnswerOrder);
      _setCurrentQuestion(activeId, forcedAnswerOrder: restoredOrder);
    }
  }

  AnswerCheckResult _recordAnswer(
    StudyQuestion question, {
    required List<String> selectedAnswerIds,
    required List<String> correctAnswerIds,
    required bool isCorrect,
  }) {
    if (_queue.isEmpty) {
      throw StateError("Quiz is already finished.");
    }
    if (_hasCheckedCurrent && question.id == _currentQuestionId) {
      throw StateError("Current question has already been checked.");
    }
    if (!_queue.contains(question.id)) {
      throw StateError("Question ${question.id} has no remaining attempts.");
    }

    final nextRemaining = _applyAnswerCounters(question.id, isCorrect: isCorrect);

    _queue.remove(question.id);
    if (nextRemaining > 0) {
      _requeue(question.id);
    }
    if (question.id == _currentQuestionId) {
      _hasCheckedCurrent = true;
    }

    return AnswerCheckResult(
      questionId: question.id,
      selectedAnswerIds: selectedAnswerIds,
      correctAnswerIds: correctAnswerIds,
      isCorrect: isCorrect,
      nextQuestionId: _queue.isEmpty ? null : _queue.first,
    );
  }

  int _applyAnswerCounters(String questionId, {required bool isCorrect}) {
    _answeredCount++;
    if (isCorrect) {
      _correctCount++;
    }

    final attempts = (_attemptsByQuestion[questionId] ?? 0) + 1;
    _attemptsByQuestion[questionId] = attempts;
    final nextRemaining = _computeNextRemaining(questionId, attempts: attempts, isCorrect: isCorrect);
    _remainingByQuestion[questionId] = nextRemaining;
    return nextRemaining;
  }

  int _computeNextRemaining(String questionId, {required int attempts, required bool isCorrect}) {
    final currentRemaining = _remainingByQuestion[questionId] ?? 0;
    final maxRepetitions = settings.maxQuestionRepetitions;
    if (maxRepetitions != null && attempts >= maxRepetitions) {
      _masteredQuestionIds.add(questionId);
      return 0;
    }

    final int updated;
    if (isCorrect) {
      updated = max(0, currentRemaining - 1);
      if (updated == 0) {
        _masteredQuestionIds.add(questionId);
      }
    } else {
      _masteredQuestionIds.remove(questionId);
      updated = settings.repeatWrongAnswers
          ? max(0, currentRemaining + settings.wrongAnswerRepetitions)
          : max(0, currentRemaining - 1);
    }

    return updated;
  }

  void _requeue(String questionId) {
    if (!settings.randomOrder || _queue.isEmpty) {
      _queue.add(questionId);
      return;
    }
    final insertIndex = 1 + _random.nextInt(_queue.length);
    _queue.insert(insertIndex, questionId);
  }

  void _setCurrentQuestion(String questionId, {List<String>? forcedAnswerOrder}) {
    final base = _questionsById[questionId]!;
    final order = forcedAnswerOrder ?? _buildAnswerOrder(base);
    final byId = <String, StudyAnswer>{for (final answer in base.answers) answer.id: answer};
    _currentQuestionId = questionId;
    _currentAnswerOrder = List<String>.unmodifiable(order);
    _currentQuestion = base.withAnswers(<StudyAnswer>[for (final id in order) byId[id]!]);
  }

  List<String> _buildAnswerOrder(StudyQuestion question) {
    final ids = <String>[for (final answer in question.answers) answer.id];
    if (settings.randomOrder && _shufflesAnswers(question)) {
      ids.shuffle(_random);
    }
    return ids;
  }

  static bool _shufflesAnswers(StudyQuestion question) {
    return question.type == StudyQuestionType.singleChoice || question.type == StudyQuestionType.multipleChoice;
  }

  List<String>? _validAnswerOrder(String questionId, List<String> candidate) {
    final answers = _questionsById[questionId]!.answers;
    if (candidate.length != answers.length) {
      return null;
    }
    final expectedIds = <String>{for (final answer in answers) answer.id};
    final candidateIds = candidate.toSet();
    if (candidateIds.length != expectedIds.length || !candidateIds.containsAll(expectedIds)) {
      return null;
    }
    return candidate;
  }

  StudyQuestion _requireQuestion(String questionId) {
    final question = _questionsById[questionId];
    if (question == null) {
      throw ArgumentError.value(questionId, "questionId", "Unknown question id.");
    }
    return question;
  }

  static Map<String, StudyQuestion> _indexQuestions(List<StudyQuestion> questions) {
    final indexed = <String, StudyQuestion>{};
    for (final question in questions) {
      if (indexed.containsKey(question.id)) {
        throw ArgumentError.value(question.id, "questions", "Duplicate question id.");
      }
      indexed[question.id] = question;
    }
    return indexed;
  }

  static List<String> _correctAnswerIds(StudyQuestion question) {
    return <String>[
      for (final answer in question.answers)
        if (answer.isCorrect) answer.id,
    ];
  }

  static List<String> _uniqueIds(Iterable<String> ids) {
    final seen = <String>{};
    return <String>[
      for (final id in ids)
        if (seen.add(id)) id,
    ];
  }

  static bool _matchesCorrectAnswers(StudyQuestion question, List<String> selectedIds, List<String> correctIds) {
    if (correctIds.isEmpty && !question.isMultipleChoice) {
      return false;
    }
    if (selectedIds.length != correctIds.length) {
      return false;
    }
    final correctSet = correctIds.toSet();
    return selectedIds.every(correctSet.contains);
  }
}
