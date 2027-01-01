import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/auth/data/flutter_secure_key_value_storage.dart";
import "package:mobile_testownik/features/auth/data/secure_token_store.dart";
import "package:mobile_testownik/features/auth/domain/auth_tokens.dart";

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test("writes and reads the complete token set", () async {
    final storage = FlutterSecureKeyValueStorage(const FlutterSecureStorage());
    final store = SecureTokenStore(storage);
    const tokens = AuthTokens(accessToken: "test-access", refreshToken: "test-refresh");

    await store.write(tokens);
    final result = await store.read();

    expect(result?.accessToken, "test-access");
    expect(result?.refreshToken, "test-refresh");
    expect(result?.tokenType, "bearer");
  });
  test("rejects tokens with an empty access token", () async {
    final store = SecureTokenStore(FlutterSecureKeyValueStorage(const FlutterSecureStorage()));

    await expectLater(
      store.write(const AuthTokens(accessToken: "", refreshToken: "test-refresh")),
      throwsArgumentError,
    );
  });

  test("rejects tokens with an empty refresh token", () async {
    final store = SecureTokenStore(FlutterSecureKeyValueStorage(const FlutterSecureStorage()));

    await expectLater(
      store.write(const AuthTokens(accessToken: "test-access", refreshToken: "")),
      throwsArgumentError,
    );
  });

  test("clear removes the token set", () async {
    final storage = FlutterSecureKeyValueStorage(const FlutterSecureStorage());
    final store = SecureTokenStore(storage);
    const tokens = AuthTokens(accessToken: "test-access", refreshToken: "test-refresh");

    await store.write(tokens);
    await store.clear();

    expect(await store.read(), isNull);
  });
  test("rejects malformed stored token data", () async {
    FlutterSecureStorage.setMockInitialValues({"testownik.auth.tokens.v1": "this is not valid JSON"});

    final store = SecureTokenStore(FlutterSecureKeyValueStorage(const FlutterSecureStorage()));

    await expectLater(store.read(), throwsA(isA<FormatException>()));
  });

  test("rejects a token type other than bearer", () async {
    FlutterSecureStorage.setMockInitialValues({
      "testownik.auth.tokens.v1": '{"accessToken":"test-access","refreshToken":"test-refresh","tokenType":"other"}',
    });

    final store = SecureTokenStore(FlutterSecureKeyValueStorage(const FlutterSecureStorage()));

    await expectLater(store.read(), throwsA(isA<FormatException>()));
  });
}
