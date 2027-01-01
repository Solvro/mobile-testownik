import "dart:convert";
import "../domain/auth_tokens.dart";
import "../domain/token_store.dart";
import "secure_key_value_storage.dart";

final class SecureTokenStore implements TokenStore {
  SecureTokenStore(this._storage);

  static const _storageKey = "testownik.auth.tokens.v1";

  final SecureKeyValueStorage _storage;

  @override
  Future<AuthTokens?> read() async {
    final raw = await _storage.read(_storageKey);
    if (raw == null) return null;

    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const FormatException("Stored auth tokens are invalid.");
    }
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException("Stored auth tokens are invalid.");
    }

    final accessToken = decoded["accessToken"];
    final refreshToken = decoded["refreshToken"];
    final tokenType = decoded["tokenType"];

    if (accessToken is! String ||
        accessToken.isEmpty ||
        refreshToken is! String ||
        refreshToken.isEmpty ||
        tokenType != "bearer") {
      throw const FormatException("Stored auth tokens are invalid.");
    }

    return AuthTokens(accessToken: accessToken, refreshToken: refreshToken);
  }

  @override
  Future<void> write(AuthTokens tokens) async {
    if (tokens.accessToken.isEmpty || tokens.refreshToken.isEmpty) {
      throw ArgumentError("Auth tokens must not be empty.");
    }

    final value = jsonEncode({
      "accessToken": tokens.accessToken,
      "refreshToken": tokens.refreshToken,
      "tokenType": tokens.tokenType,
    });
    await _storage.write(_storageKey, value);
  }

  @override
  Future<void> clear() {
    return _storage.delete(_storageKey);
  }
}
