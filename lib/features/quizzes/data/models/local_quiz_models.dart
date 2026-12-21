import "package:flutter/foundation.dart";

@immutable
final class LocalFolder {
  const LocalFolder({
    required this.localId,
    this.serverId,
    required this.name,
    this.parentLocalId,
    this.parentServerId,
    this.quizzesCount = 0,
    this.folderType = "regular",
    required this.createdAt,
    required this.syncStatus,
  });

  final String localId;
  final String? serverId;
  final String name;
  final String? parentLocalId;
  final String? parentServerId;
  final int quizzesCount;
  final String folderType;
  final DateTime createdAt;
  final int syncStatus;
}

@immutable
final class LocalQuizMeta {
  const LocalQuizMeta({
    required this.serverId,
    required this.title,
    this.description,
    this.creatorName,
    this.folderLocalId,
    required this.version,
    this.downloadedVersion,
    this.isDownloaded = false,
    this.archivedAt,
    this.deletedAt,
    this.lastUsedAt,
    this.canEdit = false,
    this.isAnonymous = false,
    this.questionCount,
    this.averageRating,
    this.reviewCount,
    this.userRating,
    this.downloadedAt,
    this.lastStudiedAt,
    this.updatedAt,
    this.lastSyncedAt,
  });

  final String serverId;
  final String title;
  final String? description;
  final String? creatorName;
  final String? folderLocalId;
  final int version;
  final int? downloadedVersion;
  final bool isDownloaded;
  final DateTime? archivedAt;
  final DateTime? deletedAt;
  final DateTime? lastUsedAt;
  final bool canEdit;
  final bool isAnonymous;
  final int? questionCount;
  final double? averageRating;
  final int? reviewCount;
  final int? userRating;
  final DateTime? downloadedAt;
  final DateTime? lastStudiedAt;
  final DateTime? updatedAt;
  final DateTime? lastSyncedAt;
}

@immutable
final class LocalAnswer {
  const LocalAnswer({
    required this.serverId,
    required this.order,
    required this.text,
    this.imageUrl,
    this.localImagePath,
    required this.isCorrect,
  });

  final String serverId;
  final int order;
  final String text;
  final String? imageUrl;
  final String? localImagePath;
  final bool isCorrect;
}

@immutable
final class LocalQuestion {
  const LocalQuestion({
    required this.serverId,
    required this.order,
    required this.text,
    this.imageUrl,
    this.localImagePath,
    this.explanation,
    required this.type,
    this.openMatching,
    this.isMarkdownEnabled = false,
    this.answers = const [],
  });

  final String serverId;
  final int order;
  final String text;
  final String? imageUrl;
  final String? localImagePath;
  final String? explanation;
  final String type;
  final String? openMatching;
  final bool isMarkdownEnabled;
  final List<LocalAnswer> answers;
}

@immutable
final class LocalQuiz {
  const LocalQuiz({required this.meta, this.questions = const []});

  final LocalQuizMeta meta;
  final List<LocalQuestion> questions;
}

/// Placeholder slot for the active local study session (to be expanded in A10).
@immutable
final class LocalStudySession {
  const LocalStudySession({required this.quizServerId, required this.payloadJson, required this.updatedAt});

  final String quizServerId;
  final String payloadJson;
  final DateTime updatedAt;
}
