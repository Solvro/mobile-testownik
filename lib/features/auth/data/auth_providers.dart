import "package:flutter_secure_storage/flutter_secure_storage.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";

import "../domain/token_store.dart";
import "flutter_secure_key_value_storage.dart";
import "secure_key_value_storage.dart";
import "secure_token_store.dart";

final secureKeyValueStorageProvider = Provider<SecureKeyValueStorage>((ref) {
  return FlutterSecureKeyValueStorage(const FlutterSecureStorage());
});

final tokenStoreProvider = Provider<TokenStore>((ref) {
  final storage = ref.watch(secureKeyValueStorageProvider);
  return SecureTokenStore(storage);
});
