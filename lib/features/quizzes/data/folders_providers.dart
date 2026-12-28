import "package:hooks_riverpod/hooks_riverpod.dart";

import "../../../core/network/api_client_provider.dart";
import "../domain/folder.dart";
import "../domain/folders_repository.dart";
import "api_folders_remote_source.dart";
import "cached_folders_repository.dart";
import "folders_remote_source.dart";
import "quizzes_local_source_providers.dart";

final foldersRemoteSourceProvider = Provider<FoldersRemoteSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ApiFoldersRemoteSource(apiClient);
});

final foldersRepositoryProvider = Provider<FoldersRepository>((ref) {
  final foldersLocalSource = ref.watch(foldersLocalSourceProvider);
  final foldersRemoteSource = ref.watch(foldersRemoteSourceProvider);
  return CachedFoldersRepository(foldersLocalSource, foldersRemoteSource);
});

final rootFoldersProvider = StreamProvider<List<Folder>>((ref) {
  final folderRepository = ref.watch(foldersRepositoryProvider);
  return folderRepository.watchRootFolders();
});

final subFoldersProvider = StreamProvider.autoDispose.family<List<Folder>, String>((ref, parentFolderId) {
  return ref.watch(foldersRepositoryProvider).watchSubFolders(parentFolderId);
});

final folderByTypeProvider = StreamProvider.autoDispose.family<Folder?, String>((ref, folderType) {
  return ref.watch(foldersRepositoryProvider).watchFolderByType(folderType);
});

final folderProvider = StreamProvider.autoDispose.family<Folder?, String>((ref, folderId) {
  return ref.watch(foldersRepositoryProvider).watchFolder(folderId);
});

final initialFoldersRefreshProvider = FutureProvider<void>(retry: (_, _) => null, (ref) async {
  await ref.watch(foldersRepositoryProvider).refresh();
});
