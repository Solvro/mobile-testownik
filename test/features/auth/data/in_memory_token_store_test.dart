import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/auth/data/in_memory_token_store.dart";
import "package:mobile_testownik/features/auth/domain/auth_tokens.dart";

void main() {
  group("InMemoryTOkenStore", () {
    test("read returns null when nothing was saved", () async {
      final store = InMemoryTokenStore();

      expect(await store.read(), isNull);
    });
    test("read returns the tokens that were written", () async {
      final store = InMemoryTokenStore();
      const tokens = AuthTokens(accessToken: "test-access", refreshToken: "test-refresh");

      await store.write(tokens);
      final result = await store.read();

      expect(result?.accessToken, "test-access");
      expect(result?.refreshToken, "test-refresh");
      expect(result?.tokenType, "bearer");
    });
    test("clear removees the saved tokens", () async {
      final store = InMemoryTokenStore();
      const tokens = AuthTokens(accessToken: "test-access", refreshToken: "test-refresh");

      await store.write(tokens);
      await store.clear();

      expect(await store.read(), isNull);
    });
  });
}
