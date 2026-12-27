import "package:dio/dio.dart";

import "oauth_config.dart";

final class OAuthTokens {
  const OAuthTokens({
    required this.accessToken,
    required this.refreshToken,
  });

  final String accessToken;
  final String refreshToken;
}

class OAuthRepository {
  OAuthRepository(this._dio);

  final Dio _dio;

  Future<OAuthTokens> exchangeCode({
    required String code,
    required String codeVerifier,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
    "${OAuthConfig.apiUrl}/oauth/token/",
    data: {
      "grant_type": "authorization_code",
      "client_id": OAuthConfig.clientId,
      "redirect_uri": OAuthConfig.redirectUri,
      "code": code,
      "code_verifier": codeVerifier,
    },
    options: Options(
      contentType: Headers.formUrlEncodedContentType,
    ),
    );

    final data = response.data;
    if (data == null) {
      throw const FormatException("Empty token response");
    }

    final accessToken = data["access_token"];
    final refreshToken = data["refresh_token"];
    final tokenType = data["token_type"];

    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        tokenType is! String ||
        tokenType.toLowerCase() != "bearer") {
      throw const FormatException("Invalid token response");
    }

    return OAuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }
}
