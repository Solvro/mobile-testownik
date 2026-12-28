import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";

import "../../../../core/network/api_failure.dart";
import "../../../../core/theme/app_colors.dart";
import "../../../../core/theme/app_radii.dart";
import "../../../../core/theme/app_shadows.dart";
import "../../../../core/theme/app_typography.dart";
import "../../../../core/widgets/gradient_scaffold_background.dart";
import "../../../../core/widgets/surface_card.dart";
import "../../data/folders_providers.dart";
import "../../domain/folder.dart";
import "../widgets/folder_list_tile.dart";

class FolderScreen extends ConsumerWidget {
  const FolderScreen({super.key, required this.folder, required this.onBack, required this.onOpenFolder});

  final Folder folder;
  final VoidCallback onBack;
  final ValueChanged<Folder> onOpenFolder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subFolders = ref.watch(subFoldersProvider(folder.id));
    final currentFolder = ref.watch(folderProvider(folder.id)).value ?? folder;
    ref.listen(folderProvider(folder.id), (_, next) {
      if (next.hasValue && next.value == null) onBack();
    });

    return GradientScaffoldBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              await ref.read(foldersRepositoryProvider).refresh();
            } on ApiFailure catch (failure) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failure.displayMessage)));
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        unawaited(HapticFeedback.lightImpact());
                        onBack();
                      },
                      behavior: HitTestBehavior.opaque,
                      child: SizedBox(
                        height: 40,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              LucideIcons.chevronLeft,
                              size: 20,
                              color: AppColors.accentForeground,
                              semanticLabel: "Wróć do quizów",
                            ),
                            const SizedBox(width: 2),
                            Text("Quizy", style: AppTypography.label.copyWith(color: AppColors.accentForeground)),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: IconButton(
                        tooltip: "Więcej opcji",
                        onPressed: () {
                          unawaited(HapticFeedback.lightImpact());
                        },
                        icon: const Icon(
                          LucideIcons.ellipsisVertical,
                          size: 18,
                          color: AppColors.foreground,
                          semanticLabel: "Więcej opcji",
                        ),
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.md)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(AppRadii.xl),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        LucideIcons.folder,
                        size: 24,
                        color: AppColors.accentForeground,
                        semanticLabel: "Folder",
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(currentFolder.name, style: AppTypography.heading),
                          Text(
                            "Quizy: ${currentFolder.quizzesCount} · Podfoldery: ${currentFolder.subfoldersCount}",
                            style: AppTypography.bodySm.copyWith(color: AppColors.mutedForeground),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    border: Border.all(color: AppColors.border),
                    boxShadow: AppShadows.xs,
                  ),
                  child: TextField(
                    style: AppTypography.body,
                    decoration: InputDecoration(
                      hintText: "Szukaj w folderze",
                      hintStyle: AppTypography.body.copyWith(color: AppColors.mutedForeground.withValues(alpha: 0.7)),
                      prefixIcon: const Icon(
                        LucideIcons.search,
                        size: 16,
                        color: AppColors.mutedForeground,
                        semanticLabel: "Szukaj",
                      ),
                      prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 40),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                subFolders.when(
                  data: (folders) {
                    if (folders.isEmpty) return const SizedBox.shrink();

                    return SurfaceCard(
                      child: Column(
                        children: [
                          for (int i = 0; i < folders.length; i++)
                            FolderListTile(
                              folder: folders[i],
                              showDivider: i < folders.length - 1,
                              onTap: () => onOpenFolder(folders[i]),
                            ),
                        ],
                      ),
                    );
                  },
                  // Temporary loading and error states, to be replaced with the E2 skeleton and error view.
                  error: (Object error, StackTrace stackTrace) => const Text("Nie udało się wczytać folderów"),
                  loading: () => const CircularProgressIndicator(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
