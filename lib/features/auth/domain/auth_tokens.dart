final class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
  String get tokenType => "bearer";

  @override
  String toString() =>
      "AuthTokens(accessToken: [REDACTED], "
      "refreshToken: [REDACTED], "
      "tokenType: $tokenType)";
}
