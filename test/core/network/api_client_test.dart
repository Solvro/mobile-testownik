import "dart:typed_data";

import "package:dio/dio.dart";
import "package:flutter_test/flutter_test.dart";

import "package:mobile_testownik/core/network/api_client.dart";
import "package:mobile_testownik/core/network/api_failure.dart";

class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) =>
      _handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(int status, String body) {
  return ResponseBody.fromString(
    body,
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Future<ResponseBody> fail(RequestOptions o, DioExceptionType type) {
  throw DioException(requestOptions: o, type: type);
}

ApiClient makeClient(Future<ResponseBody> Function(RequestOptions) handler) {
  final dio = Dio(BaseOptions(baseUrl: "http://test"))..httpClientAdapter = FakeAdapter(handler);
  return ApiClient(dio: dio);
}

void main() {
  test("404 z detail daje NotFoundFailure z tekstem serwera", () async {
    final client = makeClient((_) async => jsonResponse(404, '{"detail": "Quiz nie istnieje"}'));

    await expectLater(
      client.get<Map<String, dynamic>>("/quizzes/1/"),
      throwsA(isA<NotFoundFailure>().having((f) => f.serverMessage, "serverMessage", "Quiz nie istnieje")),
    );
  });
  group("mapowanie statusów HTTP", () {
    final cases = <(int, Matcher)>[
      (400, isA<ValidationFailure>()),
      (401, isA<UnauthorizedFailure>()),
      (403, isA<ForbiddenFailure>()),
      (404, isA<NotFoundFailure>()),
      (409, isA<ConflictFailure>()),
      (429, isA<ThrottledFailure>()),
      (503, isA<MaintenanceFailure>()),
      (500, isA<ServerUnavailableFailure>()),
    ];

    for (final (status, matcher) in cases) {
      test("$status", () async {
        final client = makeClient((_) async => jsonResponse(status, "{}"));

        await expectLater(client.get<Map<String, dynamic>>("/quizzes/"), throwsA(matcher));
      });
    }
  });

  group("tekst z serwera", () {
    test("lista w detail jest ignorowana", () async {
      final client = makeClient((_) async => jsonResponse(400, '{"detail": ["pole wymagane"]}'));

      await expectLater(
        client.get<Map<String, dynamic>>("/quizzes/"),
        throwsA(isA<ValidationFailure>().having((f) => f.serverMessage, "serverMessage", isNull)),
      );
    });

    test("HTML z awarii nie trafia do serverMessage", () async {
      final client = makeClient(
        (_) async => ResponseBody.fromString(
          "<html>Internal Server Error</html>",
          500,
          headers: {
            Headers.contentTypeHeader: ["text/html"],
          },
        ),
      );

      await expectLater(
        client.get<Map<String, dynamic>>("/quizzes/"),
        throwsA(isA<ServerUnavailableFailure>().having((f) => f.serverMessage, "serverMessage", isNull)),
      );
    });
  });

  group("błędy bez odpowiedzi serwera", () {
    test("receiveTimeout daje TimeoutFailure", () async {
      final client = makeClient((o) => fail(o, DioExceptionType.receiveTimeout));

      await expectLater(client.get<Map<String, dynamic>>("/quizzes/"), throwsA(isA<TimeoutFailure>()));
    });

    test("connectionError daje OfflineFailure", () async {
      final client = makeClient((o) => fail(o, DioExceptionType.connectionError));

      await expectLater(client.get<Map<String, dynamic>>("/quizzes/"), throwsA(isA<OfflineFailure>()));
    });
  });

  group("serverReachability", () {
    final cases = <(String, Future<ResponseBody> Function(RequestOptions), bool)>[
      ("brak sieci", (o) => fail(o, DioExceptionType.connectionError), false),
      ("timeout", (o) => fail(o, DioExceptionType.receiveTimeout), false),
      ("502", (_) async => jsonResponse(502, "{}"), false),
      ("503", (_) async => jsonResponse(503, "{}"), false),
      ("504", (_) async => jsonResponse(504, "{}"), false),
      ("500", (_) async => jsonResponse(500, "{}"), true),
      ("404", (_) async => jsonResponse(404, "{}"), true),
      ("200", (_) async => jsonResponse(200, "{}"), true),
    ];

    for (final (name, handler, expected) in cases) {
      test(name, () async {
        final client = makeClient(handler);
        final signal = expectLater(client.serverReachability, emits(expected));

        try {
          await client.get<Map<String, dynamic>>("/quizzes/");
        } on ApiFailure {
          // błąd jest oczekiwany, liczy się sygnał
        }

        await signal;
      });
    }
  });
}
