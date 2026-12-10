import "package:flutter/foundation.dart";

@immutable
final class DatabaseCorruptionReport {
  final String entityType;
  final String recordId;
  final String errorType;

  const DatabaseCorruptionReport({required this.entityType, required this.recordId, required this.errorType});
}

typedef DatabaseCorruptionReporter = void Function(DatabaseCorruptionReport report);

/// Thrown instead of opening a database that this version of the app can't safely use.
final class DatabaseCorruptedException implements Exception {
  final DatabaseCorruptionReport report;

  const DatabaseCorruptedException(this.report);

  @override
  String toString() => "DatabaseCorruptedException: ${report.entityType} ${report.recordId} (${report.errorType})";
}

/// Default reporter. Passes the report to the global Flutter error handler.
void reportDatabaseCorruption(DatabaseCorruptionReport report) {
  FlutterError.reportError(FlutterErrorDetails(exception: DatabaseCorruptedException(report), library: "database"));
}
