import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/quizzes/data/api_folders_remote_source.dart";

import "../../../core/network/api_client_test.dart";

void main() {
  test("fetchAll maps server folders", () async {
    final client = makeClient(
      (_) async => jsonResponse(
        200,
        '[{"id": "f-1", "name": "Sesja", "created_at": "2026-02-14T10:00:00Z", "parent": null, "subfolders": [], "quizzes": ["q-1", "q-2", "q-3"], "folder_type": "regular"}]',
      ),
    );
    final source = ApiFoldersRemoteSource(client);
    final folders = await source.fetchAll();
    expect(folders.single.name, "Sesja");
    expect(folders.single.quizzesCount, 3);
    expect(folders.single.parentServerId, null);
  });
}
