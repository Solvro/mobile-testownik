import "package:dio/dio.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "oauth_repository.dart";
import "pending_auth_store.dart";
import "secure_key_value_storage.dart";

final secureStorageProvider = Provider<SecureKeyValueStorage>((ref) {
  return const FlutterSecureKeyValueStorage(); // C2 implements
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
