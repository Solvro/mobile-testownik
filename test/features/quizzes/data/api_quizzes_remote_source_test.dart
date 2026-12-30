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

  test("fetchAll adds archived quizzes", () async {
    final client = makeClient((options) async {
      if (options.path == "/folders/") {
        return jsonResponse(200, '''
        [
          {"id": "root", "name": "Moje quizy", "parent": null, "quizzes": ["q-1"], "folder_type": "regular"},
          {"id": "f-archive", "name": "Archiwum", "parent": "root", "quizzes": ["q-2"], "folder_type": "archive"},
          {"id": "f-trash", "name": "Kosz", "parent": "root", "quizzes": ["q-3"], "folder_type": "trash"}
        ]
        ''');
      }
      if (options.path == "/quizzes/q-2/metadata/") {
        return jsonResponse(200, '''
        {
          "id": "q-2",
          "title": "Algebra",
          "description": null,
          "creator": {"id": "u-1", "full_name": "Jan Testowy"},
          "is_anonymous": false,
          "updated_at": "2026-02-13T10:00:00Z",
          "archived_at": "2026-02-13T10:00:00Z",
          "deleted_at": null,
          "last_used_at": null,
          "version": 4,
          "can_edit": true,
          "folder": {"id": "f-archive", "name": "Archiwum", "parent": "root", "folder_type": "archive"},
          "quiz_rating": null,
          "average_rating": null,
          "review_count": 0,
          "question_count": 12
        }
        ''');
      }
      if (options.path == "/quizzes/") {
        return jsonResponse(200, '''
        [
          {
            "id": "q-1",
            "title": "Fizyka",
            "description": null,
            "creator": {"id": "u-1", "full_name": "Jan Testowy"},
            "is_anonymous": false,
            "updated_at": "2026-02-13T10:00:00Z",
            "archived_at": null,
            "deleted_at": null,
            "last_used_at": null,
            "version": 1,
            "can_edit": true,
            "folder": {"id": "root", "name": "Moje quizy", "parent": null, "folder_type": "regular"},
            "quiz_rating": null,
            "average_rating": null,
            "review_count": 0
          }
        ]
        ''');
      }
      return jsonResponse(404, '{"detail": "Unexpected path: ${options.path}"}');
    });

    final quizzes = await ApiQuizzesRemoteSource(client).fetchAll();

    expect(quizzes.map((q) => q.serverId).toList(), ["q-1", "q-2"]);
    expect(quizzes.first.questionCount, isNull);

    final archived = quizzes.last;
    expect(archived.archivedAt, DateTime.utc(2026, 2, 13, 10));
    expect(archived.folderLocalId, "f-archive");
    expect(archived.version, 4);
    expect(archived.questionCount, 12);
  });
}
