import "package:hooks_riverpod/hooks_riverpod.dart";

import "api_client.dart";

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient();
  ref.onDispose(client.dispose);
  return client;
});
