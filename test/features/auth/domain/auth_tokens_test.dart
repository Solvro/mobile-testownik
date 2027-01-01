import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/auth/domain/auth_tokens.dart";

void main() {
  test("compares token values", () {
    AuthTokens makeTokens(String access, String refresh) => AuthTokens(accessToken: access, refreshToken: refresh);

    final first = makeTokens("access", "refresh");
    final sameValues = makeTokens("access", "refresh");
    final differentAccess = makeTokens("other", "refresh");
    final differentRefresh = makeTokens("access", "other");

    expect(identical(first, sameValues), isFalse);
    expect(first, sameValues);
    expect(first.hashCode, sameValues.hashCode);
    expect(first, isNot(differentAccess));
    expect(first, isNot(differentRefresh));
  });

  test("toString does not expose token values", () {
    const tokens = AuthTokens(accessToken: "secret-access-value", refreshToken: "secret-refresh-value");

    final text = tokens.toString();

    expect(text, isNot(contains("secret-access-value")));
    expect(text, isNot(contains("secret-refresh-value")));
  });
}
