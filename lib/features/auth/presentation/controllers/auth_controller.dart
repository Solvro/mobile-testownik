import "package:dio/dio.dart";
import "package:riverpod_annotation/riverpod_annotation.dart";
import "package:url_launcher/url_launcher.dart";

import "../../data/auth_providers.dart";
import "../../data/oauth_config.dart";
import "../../data/oauth_repository.dart";
import "../../data/pending_auth_store.dart";
import "../../data/secure_key_value_storage.dart";
import "oauth_error.dart";

part "auth_controller.g.dart";

sealed class AuthLoginState {
  const AuthLoginState();

  const factory AuthLoginState.idle() = AuthLoginIdle;
  const factory AuthLoginState.loading() = AuthLoginLoading;
  const factory AuthLoginState.success() = AuthLoginSuccess;
  const factory AuthLoginState.error(OAuthError error) = AuthLoginError;
}

final class AuthLoginIdle extends AuthLoginState {
  const AuthLoginIdle();
}

final class AuthLoginLoading extends AuthLoginState {
  const AuthLoginLoading();
}

final class AuthLoginSuccess extends AuthLoginState {
  const AuthLoginSuccess();
}

final class AuthLoginError extends AuthLoginState {
  const AuthLoginError(this.error);
  final OAuthError error;
}

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  late PendingAuthStore _pendingAuthStore;
  late OAuthRepository _oauthRepository;
  late SecureKeyValueStorage _secureStorage;
  (String, String)? _lastHandledRedirectKey;

  @override
  AuthLoginState build() {
    _pendingAuthStore = ref.watch(pendingAuthStoreProvider);
    _oauthRepository = ref.watch(oauthRepositoryProvider);
    _secureStorage = ref.watch(secureStorageProvider);

    final sub = _pendingAuthStore.authRedirects.listen(_handleRedirect);
    ref.onDispose(sub.cancel);

    return const AuthLoginState.idle();
  }

  Future<void> startLogin() async {
    if (state is AuthLoginLoading) return;
    state = const AuthLoginState.loading();

    final pending = await _pendingAuthStore.begin();
    final authUri = _buildAuthUri(pending);

    final launched = await launchUrl(authUri, mode: LaunchMode.inAppBrowserView);

    if (!launched) {
      await _pendingAuthStore.clear(expectedState: pending.state);
      state = const AuthLoginState.error(OAuthError.authorizationFailed);
      return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));

    if (state is AuthLoginLoading) {
      await _pendingAuthStore.clear(expectedState: pending.state);

      state = const AuthLoginState.error(OAuthError.cancelled);
    }
  }

  Future<void> _handleRedirect(Uri uri) async {
    final errorParam = uri.queryParameters["error"];
    if (errorParam != null && errorParam.isNotEmpty) {
      await _pendingAuthStore.clear(expectedState: uri.queryParameters["state"]);
      state = AuthLoginState.error(_mapOAuthError(errorParam));
      return;
    }

    final code = uri.queryParameters["code"];
    final returnedState = uri.queryParameters["state"];
    if (code == null || code.isEmpty || returnedState == null || returnedState.isEmpty) {
      state = const AuthLoginState.error(
        OAuthError.authorizationFailed,
      ); // null check added for setting _lastHandledRedirectKey
      return;
    }

    final dedupeKey = (code, returnedState);
    if (_lastHandledRedirectKey == dedupeKey) return;
    _lastHandledRedirectKey = dedupeKey;

    final pending = await _pendingAuthStore.read();
    if (pending == null || pending.state != returnedState) {
      state = const AuthLoginState.error(OAuthError.invalidState);
      return;
    }

    state = const AuthLoginState.loading();

    try {
      final tokens = await _oauthRepository.exchangeCode(code: code, codeVerifier: pending.verifier);

      await _secureStorage.write("access_token", tokens.accessToken);
      await _secureStorage.write("refresh_token", tokens.refreshToken);

      await _pendingAuthStore.clear(expectedState: pending.state);

      // TODO(C6): notify session controller that we're logged in

      state = const AuthLoginState.success();
    } on DioException {
      await _pendingAuthStore.clear(expectedState: pending.state);
      state = const AuthLoginState.error(OAuthError.networkError);
    } on FormatException {
      await _pendingAuthStore.clear(expectedState: pending.state);
      state = const AuthLoginState.error(OAuthError.invalidToken);
    }
  }

  OAuthError _mapOAuthError(String error) {
    return switch (error) {
      "no_email" => OAuthError.noEmail,
      "user_banned" => OAuthError.userBanned,
      "not_student" => OAuthError.notStudent,
      "invalid_token" => OAuthError.invalidToken,
      "authorization_failed" => OAuthError.authorizationFailed,
      "usos_unavailable" => OAuthError.usosUnavailable,
      "access_denied" || "cancelled" => OAuthError.cancelled,
      _ => OAuthError.authorizationFailed,
    };
  }

  Uri _buildAuthUri(PendingAuthBeginResult pending) {
    return Uri.parse(OAuthConfig.webUrl).replace(
      path: "/oauth/authorize",
      queryParameters: {
        "client_id": OAuthConfig.clientId,
        "redirect_uri": OAuthConfig.redirectUri,
        "response_type": OAuthConfig.responseType,
        "code_challenge_method": OAuthConfig.codeChallengeMethod,
        "code_challenge": pending.codeChallenge,
        "state": pending.state,
        "scope": OAuthConfig.scopes,
      },
    );
  }
}
