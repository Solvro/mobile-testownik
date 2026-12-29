import "package:dio/dio.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "oauth_repository.dart";
import "pending_auth_store.dart";
import "secure_key_value_storage.dart";

// this is a temporary class for compilation until C2 is implemented
class TemporarySecureKeyValueStorage implements SecureKeyValueStorage {
  final _storage = <String, String>{};

  @override
  Future<String?> read(String key) async => _storage[key];

  @override
  Future<void> write(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _storage.remove(key);
  }
}

final secureStorageProvider = Provider<SecureKeyValueStorage>((ref) {
  return TemporarySecureKeyValueStorage(); // C2 implements
});

final pendingAuthStoreProvider = Provider<PendingAuthStore>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return PendingAuthStore(storage: storage);
});

final authRedirectsStreamProvider = Provider<Stream<Uri>>((ref) {
  final store = ref.watch(pendingAuthStoreProvider);
  return store.authRedirects;
});

final oauthRepositoryProvider = Provider<OAuthRepository>((ref) {
  return OAuthRepository(Dio());
});
