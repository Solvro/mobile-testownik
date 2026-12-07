import "package:hooks_riverpod/hooks_riverpod.dart";

import "objectbox_store.dart";

final objectBoxStoreProvider = Provider<ObjectBoxStore>((ref) {
  throw UnimplementedError("objectBoxStoreProvider must be overridden with an opened ObjectBoxStore.");
});
