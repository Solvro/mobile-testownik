import "dart:async";
import "dart:io";

import "package:flutter/foundation.dart";
import "package:flutter_test/flutter_test.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:mobile_testownik/core/database/database_corruption.dart";
import "package:mobile_testownik/core/database/database_notifier.dart";
import "package:mobile_testownik/core/database/database_providers.dart";
import "package:mobile_testownik/core/database/objectbox_store.dart";
import "package:mobile_testownik/features/quizzes/data/models/local_quiz_models.dart";
import "package:mobile_testownik/features/quizzes/data/quizzes_local_source_providers.dart";

void main() {
  late Directory tempDir;
  late ProviderContainer container;

  DatabaseNotifier database() => container.read(databaseProvider.notifier);

  Future<void> saveQuiz(String serverId) {
    return container
        .read(quizMetaLocalSourceProvider)
        .upsert(LocalQuizMeta(serverId: serverId, title: "Math", version: 1));
  }

  Future<List<String>> readQuizIds() async {
    final quizzes = await container.read(quizMetaLocalSourceProvider).readAll();
    return quizzes.map((quiz) => quiz.serverId).toList();
  }

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync("database_notifier_test_");
    container = ProviderContainer(overrides: [databaseDirectoryProvider.overrideWithValue(tempDir.path)]);
  });

  tearDown(() {
    container.dispose();
    tempDir.deleteSync(recursive: true);
  });

  test("database is closed and local sources are unavailable before login", () {
    expect(container.read(databaseProvider), isNull);
    expect(() => container.read(quizMetaLocalSourceProvider), throwsA(anything));
  });

  test("logout closes the database and keeps user data on the device", () async {
    await database().openFor("user-a");
    final store = container.read(databaseProvider)!;
    await saveQuiz("user-a-quiz");

    database().close();
    expect(store.store.isClosed(), isTrue);
    expect(container.read(databaseProvider), isNull);
    expect(() => container.read(quizMetaLocalSourceProvider), throwsA(anything));

    await database().openFor("user-a");
    expect(await readQuizIds(), ["user-a-quiz"]);
  });

  test("account change closes the previous database and separates data", () async {
    await database().openFor("user-a");
    final storeOfUserA = container.read(databaseProvider)!;
    await saveQuiz("user-a-quiz");

    await database().openFor("user-b");
    expect(storeOfUserA.store.isClosed(), isTrue);
    expect(await readQuizIds(), isEmpty);
    await saveQuiz("user-b-quiz");

    await database().openFor("user-a");
    expect(await readQuizIds(), ["user-a-quiz"]);
  });
  test("opening for the same user keeps the same database", () async {
    await database().openFor("user-a");
    final store = container.read(databaseProvider);
    await database().openFor("user-a");
    expect(container.read(databaseProvider), same(store));
    expect(store!.store.isClosed(), isFalse);
  });

  test("logout during opening leaves the database closed", () async {
    final opening = database().openFor("user-a");
    await Future<void>.value();
    database().close();
    await opening;
    expect(container.read(databaseProvider), isNull);

    // Would fail if the abandoned opening had left the directory open.
    final store = await ObjectBoxStore.create(userId: "user-a", customDirectory: tempDir.path);
    store.close();
  });

  test("the last of quick account changes wins", () async {
    final openings = [database().openFor("user-a"), database().openFor("user-b"), database().openFor("user-a")];
    await Future.wait(openings);
    expect(container.read(databaseProvider)?.userId, "user-a");
  });

  test("failed opening reports the error and does not block the next one", () async {
    await expectLater(database().openFor("../escape"), throwsArgumentError);
    expect(container.read(databaseProvider), isNull);

    await database().openFor("user-a");
    expect(container.read(databaseProvider)?.userId, "user-a");
  });

  test("corrupted database is reported, stays closed and does not block other accounts", () async {
    final reports = <DatabaseCorruptionReport>[];
    container = ProviderContainer(
      overrides: [
        databaseDirectoryProvider.overrideWithValue(tempDir.path),
        databaseCorruptionReporterProvider.overrideWithValue(reports.add),
      ],
    );
    await database().openFor("user-a");
    final store = container.read(databaseProvider)!;
    final meta = store.databaseMeta.getAll().single;
    meta.schemaVersion = 99;
    store.databaseMeta.put(meta);
    database().close();

    await expectLater(database().openFor("user-a"), throwsA(isA<DatabaseCorruptedException>()));
    expect(reports.single.errorType, "invalid_schema_version_99");
    expect(container.read(databaseProvider), isNull);

    await database().openFor("user-b");
    expect(container.read(databaseProvider)?.userId, "user-b");
  });

  test("by default corruption goes to the Flutter error handler", () {
    final oldHandler = FlutterError.onError;
    addTearDown(() => FlutterError.onError = oldHandler);
    final errors = <FlutterErrorDetails>[];
    FlutterError.onError = errors.add;

    container.read(databaseCorruptionReporterProvider)(
      const DatabaseCorruptionReport(entityType: "Test", recordId: "1", errorType: "broken"),
    );
    expect(errors.single.exception, isA<DatabaseCorruptedException>());
  });

  test("logout does not break an active watch", () async {
    await database().openFor("user-a");
    final errors = <Object>[];
    final events = <int>[];
    final subscription = container
        .read(quizMetaLocalSourceProvider)
        .watchAll()
        .listen((list) => events.add(list.length), onError: errors.add);
    await pumpEventQueue();
    unawaited(saveQuiz("user-a-quiz"));
    database().close();
    await pumpEventQueue();
    expect(events, isNotEmpty);
    expect(errors, isEmpty);
    await subscription.cancel();
  });

  test("disposing the container closes the database", () async {
    await database().openFor("user-a");
    final store = container.read(databaseProvider)!;
    container.dispose();
    expect(store.store.isClosed(), isTrue);
  });
}
