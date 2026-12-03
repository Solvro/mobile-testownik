import "package:flutter/foundation.dart";

@immutable
final class DatabaseCorruptionReport {
  final String entityType;
  final String recordId;
  final String errorType;

  const DatabaseCorruptionReport({required this.entityType, required this.recordId, required this.errorType});
}

typedef DatabaseCorruptionReporter = void Function(DatabaseCorruptionReport report);
