import "package:hooks_riverpod/hooks_riverpod.dart";

import "database_notifier.dart";
import "objectbox_store.dart";

/// Opens and closes the database, see [DatabaseNotifier].
final databaseProvider = NotifierProvider<DatabaseNotifier, ObjectBoxStore?>(DatabaseNotifier.new);

/// Directory for database files. `null` means the default one, tests override it with a temporary one.
final databaseDirectoryProvider = Provider<String?>((ref) => null);

/// The opened database for local sources. Throws when nobody is logged in.
final objectBoxStoreProvider = Provider<ObjectBoxStore>((ref) {
  final store = ref.watch(databaseProvider);
  if (store == null) {
    throw StateError("Database is closed, because no user is logged in.");
  }
  return store;
});
