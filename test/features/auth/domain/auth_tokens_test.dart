import "package:flutter_test/flutter_test.dart";
import "package:mobile_testownik/features/auth/domain/auth_tokens.dart";

void main() {
  test("toString does not expose token values", () {
    const tokens = AuthTokens(accessToken: "secret-access-value", refreshToken: "secret-refresh-value");

    final text = tokens.toString();

    expect(text, isNot(contains("secret-access-value")));
    expect(text, isNot(contains("secret-refresh-value")));
  });
}
