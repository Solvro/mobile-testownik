import "../../../core/network/api_client.dart";
import "models/local_quiz_models.dart";
import "quizzes_remote_source.dart";

final class ApiQuizzesRemoteSource implements QuizzesRemoteSource {
  final ApiClient _apiClient;

  ApiQuizzesRemoteSource(this._apiClient);

  @override
  Future<List<LocalQuizMeta>> fetchAll() async {
    final response = await _apiClient.get<List<dynamic>>("/quizzes/");
    final quizzes = response.cast<Map<String, dynamic>>().map(_toLocalQuiz).toList();

    // Temporary: /quizzes/ skips archived quizzes and /library/ returns them without a version,
    // so each one is fetched separately until the backend adds it.
    final archivedIds = await _fetchArchivedIds();
    for (final id in archivedIds) {
      final json = await _apiClient.get<Map<String, dynamic>>("/quizzes/$id/metadata/");
      quizzes.add(_toLocalQuiz(json));
    }
    return quizzes;
  }

  Future<List<String>> _fetchArchivedIds() async {
    final response = await _apiClient.get<List<dynamic>>("/folders/");
    return response
        .cast<Map<String, dynamic>>()
        .where((folder) => folder["folder_type"] == "archive")
        .expand((folder) => folder["quizzes"] as List<dynamic>)
        .cast<String>()
        .toList();
  }

  LocalQuizMeta _toLocalQuiz(Map<String, dynamic> json) {
    final creator = json["creator"] as Map<String, dynamic>?;

    return LocalQuizMeta(
      serverId: json["id"] as String,
      title: json["title"] as String,
      description: json["description"] as String?,
      creatorName: creator?["full_name"] as String?,
      folderLocalId: _toFolderId(json["folder"] as Map<String, dynamic>?),
      version: json["version"] as int,
      // For now only /metadata/ returns it, so it is null for quizzes from /quizzes/.
      questionCount: json["question_count"] as int?,
      updatedAt: DateTime.parse(json["updated_at"] as String),
      archivedAt: _toDateOrNull(json["archived_at"] as String?),
      deletedAt: _toDateOrNull(json["deleted_at"] as String?),
      lastUsedAt: _toDateOrNull(json["last_used_at"] as String?),
      canEdit: json["can_edit"] as bool,
      isAnonymous: json["is_anonymous"] as bool,
      averageRating: (json["average_rating"] as num?)?.toDouble(),
      userRating: json["quiz_rating"] as int?,
      reviewCount: json["review_count"] as int,
    );
  }

  /// Quizzes in the root folder (the one without a parent) count as quizzes without a folder.
  String? _toFolderId(Map<String, dynamic>? folder) {
    if (folder == null || folder["parent"] == null) {
      return null;
    }
    return folder["id"] as String;
  }

  DateTime? _toDateOrNull(String? value) {
    if (value == null) {
      return null;
    }
    return DateTime.parse(value);
  }
}
