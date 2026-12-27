abstract final class OAuthConfig {
  static const webUrl = String.fromEnvironment(
    "WEB_URL",
    defaultValue: "https://testownik.solvro.pl",
  );
  static const apiUrl = String.fromEnvironment(
    "API_URL",
    defaultValue: "https://testownik.solvro.pl/api",
  );

  static const clientId = "testownik-mobile";
  static const redirectUri = "testownik://auth";
  static const responseType = "code";
  static const codeChallengeMethod = "S256";
  static const scopes =
      "quizzes:read quizzes:write study:read study:write "
      "user:read user:write grades:read "
      "notifications:read notifications:write "
      "feedback:write ai:read ai:write web:read";
}