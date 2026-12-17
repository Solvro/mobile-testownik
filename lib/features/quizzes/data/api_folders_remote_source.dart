import "../../../core/network/api_client.dart";
import "folders_remote_source.dart";
import "models/local_quiz_models.dart";

final class ApiFoldersRemoteSource implements FoldersRemoteSource {
  final ApiClient _apiClient;

  ApiFoldersRemoteSource(this._apiClient);

  @override
  Future<List<LocalFolder>> fetchAll() async {
    final response = await _apiClient.get<List<dynamic>>("/folders/");
    return response.cast<Map<String, dynamic>>().map(_toLocalFolder).toList();
  }

  LocalFolder _toLocalFolder(Map<String, dynamic> json) {
    return LocalFolder(
      localId: json["id"] as String,
      serverId: json["id"] as String,
      name: json["name"] as String,
      parentLocalId: json["parent"] as String?,
      parentServerId: json["parent"] as String?,
      quizzesCount: (json["quizzes"] as List<dynamic>).length,
      folderType: json["folder_type"] as String,
      createdAt: DateTime.parse(json["created_at"] as String),
      syncStatus: 0,
    );
  }
}
