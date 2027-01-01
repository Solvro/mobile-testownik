import "package:flutter/foundation.dart";

@immutable
final class AuthTokens {
  const AuthTokens({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;
  String get tokenType => "bearer";

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthTokens &&
          accessToken == other.accessToken &&
          refreshToken == other.refreshToken;

  @override
  int get hashCode => Object.hash(accessToken, refreshToken);

  @override
  String toString() =>
      "AuthTokens(accessToken: [REDACTED], "
      "refreshToken: [REDACTED], "
      "tokenType: $tokenType)";
}
