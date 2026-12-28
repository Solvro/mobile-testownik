import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:flutter_test/flutter_test.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:mobile_testownik/features/auth/data/auth_providers.dart";
import "package:mobile_testownik/features/auth/data/in_memory_token_store.dart";
import "package:mobile_testownik/features/auth/data/secure_token_store.dart";
import "package:mobile_testownik/features/auth/domain/auth_tokens.dart";

void main() {
  test("tokenStoreProvider can use an in-memory store in tests", () {
    final fakeStore = InMemoryTokenStore();

    final container = ProviderContainer.test(overrides: [tokenStoreProvider.overrideWithValue(fakeStore)]);

    expect(container.read(tokenStoreProvider), same(fakeStore));
  });
  test("creates and uses the secure token store", () async {
    FlutterSecureStorage.setMockInitialValues({});

    final container = ProviderContainer.test();
    final store = container.read(tokenStoreProvider);

    expect(store, isA<SecureTokenStore>());

    const tokens = AuthTokens(accessToken: "test-access", refreshToken: "test-refresh");

    await store.write(tokens);
    final result = await store.read();

    expect(result?.accessToken, "test-access");
    expect(result?.refreshToken, "test-refresh");
  });
}
