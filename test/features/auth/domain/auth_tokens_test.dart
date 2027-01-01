import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/auth/domain/auth_tokens.dart";

void main() {
  test("compares token values", () {
    const first = AuthTokens(accessToken: "access", refreshToken: "refresh");
    const sameValues = AuthTokens(accessToken: "access", refreshToken: "refresh");
    const differentValues = AuthTokens(accessToken: "other", refreshToken: "refresh");

    expect(first, sameValues);
    expect(first.hashCode, sameValues.hashCode);
    expect(first, isNot(differentValues));
  });

  test("toString does not expose token values", () {
    const tokens = AuthTokens(accessToken: "secret-access-value", refreshToken: "secret-refresh-value");

    final text = tokens.toString();

    expect(text, isNot(contains("secret-access-value")));
    expect(text, isNot(contains("secret-refresh-value")));
  });
}
