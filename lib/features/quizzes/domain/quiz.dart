import "package:flutter/foundation.dart";

@immutable
final class Quiz {
  const Quiz({
    required this.id,
    required this.title,
    required this.questionCount,
    required this.lastUsedAt,
    required this.isOutdated,
  });

  final String id;
  final String title;
  final int? questionCount;
  final DateTime? lastUsedAt;
  final bool isOutdated;
}
