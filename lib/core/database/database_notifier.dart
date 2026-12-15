import "package:hooks_riverpod/hooks_riverpod.dart";

import "database_corruption.dart";
import "database_providers.dart";
import "objectbox_store.dart";

/// Keeps the database of the logged in user. The state is `null` when nobody is logged in.
///
/// Closing only releases the database, files of the user always stay on the device.
class DatabaseNotifier extends Notifier<ObjectBoxStore?> {
  ObjectBoxStore? _openedStore;

  // Changes on every open and close, so an opening that is no longer wanted can be detected.
  var _requestNumber = 0;

  // ObjectBox can't open the same directory twice, so each opening waits for the previous one.
  Future<void> _lastOpening = Future.value();

  @override
  ObjectBoxStore? build() {
    ref.onDispose(_closeOpenedStore);
    return null;
  }

  /// Call after login or account change. Closes the database of the previous user first.
  ///
  /// Throws [DatabaseCorruptedException] when the database can't be safely used.
  Future<void> openFor(String userId) {
    if (_openedStore?.userId == userId) return Future.value();
    close();

    final requestNumber = _requestNumber;
    final opening = _lastOpening.then((_) => _open(userId, requestNumber));
    // A failed opening must not block the next one. The caller still receives the error.
    _lastOpening = opening.catchError((Object _) {});
    return opening;
  }

  /// Call on logout.
  void close() {
    // Cleared before closing, so nobody gets a closed store from this provider.
    state = null;
    _closeOpenedStore();
  }

  Future<void> _open(String userId, int requestNumber) async {
    if (requestNumber != _requestNumber) return;

    final store = await ObjectBoxStore.create(
      userId: userId,
      customDirectory: ref.read(databaseDirectoryProvider),
      onCorruptData: ref.read(databaseCorruptionReporterProvider),
    );

    // The user logged out or changed account while the database was opening.
    if (requestNumber != _requestNumber) {
      store.close();
      return;
    }
    _openedStore = store;
    state = store;
  }

  void _closeOpenedStore() {
    _requestNumber++;
    _openedStore?.close();
    _openedStore = null;
  }
}
