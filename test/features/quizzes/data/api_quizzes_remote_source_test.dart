import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/quizzes/data/api_quizzes_remote_source.dart";

import "../../../core/network/api_client_test.dart";

void main() {
  test("fetchAll maps server quiz", () async {
    final client = makeClient(
      (_) async => jsonResponse(200, '''
      [
        {
          "id": "q-1",
          "title": "Fizyka",
          "description": "Egzamin",
          "creator": {"id": "u-1", "full_name": "Jan Testowy"},
          "visibility": 2,
          "is_anonymous": false,
          "allow_anonymous": false,
          "is_ai_generated": false,
          "created_at": "2026-02-10T10:00:00Z",
          "updated_at": "2026-02-13T10:00:00Z",
          "archived_at": null,
          "deleted_at": null,
          "last_used_at": "2026-02-14T10:00:00Z",
          "version": 3,
          "can_edit": true,
          "folder": {"id": "f-1", "name": "Sesja", "parent": "root", "folder_type": "regular"},
          "quiz_rating": 5,
          "average_rating": 4.5,
          "review_count": 2
        }
      ]
      '''),
    );
    final source = ApiQuizzesRemoteSource(client);
    final quizzes = await source.fetchAll();
    expect(quizzes.single.title, "Fizyka");
    expect(quizzes.single.serverId, "q-1");
    expect(quizzes.single.creatorName, "Jan Testowy");
    expect(quizzes.single.version, 3);
    expect(quizzes.single.folderLocalId, "f-1");
    expect(quizzes.single.lastUsedAt, DateTime.utc(2026, 2, 14, 10));
  });
  test("fetchAll treats quiz in root folder as quiz without folder", () async {
    final client = makeClient(
      (_) async => jsonResponse(200, '''
      [
        {
          "id": "q-1",
          "title": "Fizyka",
          "description": "Egzamin",
          "creator": {"id": "u-1", "full_name": "Jan Testowy"},
          "visibility": 2,
          "is_anonymous": false,
          "allow_anonymous": false,
          "is_ai_generated": false,
          "created_at": "2026-02-10T10:00:00Z",
          "updated_at": "2026-02-13T10:00:00Z",
          "archived_at": null,
          "deleted_at": null,
          "last_used_at": "2026-02-14T10:00:00Z",
          "version": 3,
          "can_edit": true,
          "folder": {"id": "f-1", "name": "Sesja", "parent": null, "folder_type": "regular"},
          "quiz_rating": 5,
          "average_rating": 4.5,
          "review_count": 2
        }
      ]
      '''),
    );
    final source = ApiQuizzesRemoteSource(client);
    final quizzes = await source.fetchAll();
    expect(quizzes.single.folderLocalId, isNull);
  });
  test("fetchAll handles missing folder", () async {
    final client = makeClient(
      (_) async => jsonResponse(200, '''
      [
        {
          "id": "q-1",
          "title": "Fizyka",
          "description": "Egzamin",
          "creator": {"id": "u-1", "full_name": "Jan Testowy"},
          "visibility": 2,
          "is_anonymous": false,
          "allow_anonymous": false,
          "is_ai_generated": false,
          "created_at": "2026-02-10T10:00:00Z",
          "updated_at": "2026-02-13T10:00:00Z",
          "archived_at": null,
          "deleted_at": null,
          "last_used_at": "2026-02-14T10:00:00Z",
          "version": 3,
          "can_edit": true,
          "quiz_rating": 5,
          "average_rating": 4.5,
          "review_count": 2
        }
      ]
      '''),
    );
    final source = ApiQuizzesRemoteSource(client);
    final quizzes = await source.fetchAll();
    expect(quizzes.single.folderLocalId, isNull);
  });
  test("fetchAll keeps empty values as null", () async {
    final client = makeClient(
      (_) async => jsonResponse(200, '''
      [
        {
          "id": "q-1",
          "title": "Fizyka",
          "description": null,
          "creator": null,
          "visibility": 2,
          "is_anonymous": false,
          "allow_anonymous": false,
          "is_ai_generated": false,
          "created_at": "2026-02-10T10:00:00Z",
          "updated_at": "2026-02-13T10:00:00Z",
          "archived_at": null,
          "deleted_at": null,
          "last_used_at": null,
          "version": 3,
          "can_edit": true,
          "folder": {"id": "f-1", "name": "Sesja", "parent": "root", "folder_type": "regular"},
          "quiz_rating": null,
          "average_rating": null,
          "review_count": 2
        }
      ]
      '''),
    );
    final source = ApiQuizzesRemoteSource(client);
    final quizzes = await source.fetchAll();
    expect(quizzes.single.description, null);
    expect(quizzes.single.creatorName, null);
    expect(quizzes.single.lastUsedAt, null);
    expect(quizzes.single.userRating, null);
    expect(quizzes.single.averageRating, null);
  });
  test("fetchAll converts whole number rating to double", () async {
    final client = makeClient(
      (_) async => jsonResponse(200, '''
      [
        {
          "id": "q-1",
          "title": "Fizyka",
          "description": "Egzamin",
          "creator": {"id": "u-1", "full_name": "Jan Testowy"},
          "visibility": 2,
          "is_anonymous": false,
          "allow_anonymous": false,
          "is_ai_generated": false,
          "created_at": "2026-02-10T10:00:00Z",
          "updated_at": "2026-02-13T10:00:00Z",
          "archived_at": null,
          "deleted_at": null,
          "last_used_at": "2026-02-14T10:00:00Z",
          "version": 3,
          "can_edit": true,
          "folder": {"id": "f-1", "name": "Sesja", "parent": "root", "folder_type": "regular"},
          "quiz_rating": 5,
          "average_rating": 4,
          "review_count": 2
        }
      ]
      '''),
    );
    final source = ApiQuizzesRemoteSource(client);
    final quizzes = await source.fetchAll();
    expect(quizzes.single.averageRating, 4.0);
  });
}
