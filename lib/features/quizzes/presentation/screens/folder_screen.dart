import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:go_router/go_router.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";

import "../../../../core/theme/app_colors.dart";
import "../../../../core/theme/app_radii.dart";
import "../../../../core/theme/app_shadows.dart";
import "../../../../core/theme/app_typography.dart";
import "../../../../core/widgets/gradient_scaffold_background.dart";
import "../../../../l10n/l10n.dart";
import "../../domain/entities/quiz.dart";
import "../../domain/entities/quiz_folder.dart";
import "../providers/quizzes_provider.dart";
import "../widgets/quiz_list_tile.dart";
import "../widgets/quiz_mode_sheet.dart";

class FolderScreen extends ConsumerWidget {
  const FolderScreen({super.key, required this.folderId, this.folder, this.folderKind});

  final String folderId;
  final QuizFolder? folder;
  final String? folderKind;

  void _openQuiz(BuildContext context, Quiz quiz) {
    unawaited(
      context.pushNamed<void>("studyQuiz", pathParameters: {"quizId": quiz.id}, queryParameters: {"title": quiz.title}),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folderQuizzesAsync = ref.watch(folderQuizzesProvider(folderId));
    final knownFolders = ref.watch(quizFoldersProvider).asData?.value ?? <QuizFolder>[];
    final matchingFolder = knownFolders.where((item) => item.id == folderId);
    final currentFolder =
        folder ??
        (matchingFolder.isEmpty
            ? QuizFolder(
                id: folderId,
                name: switch (folderKind) {
                  "archive" => context.l10n.folderArchive,
                  "trash" => context.l10n.folderTrash,
                  _ => folderId,
                },
                quizCountLabel: "",
                detailsMeta: "",
              )
            : matchingFolder.first);

    return GradientScaffoldBackground(
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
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
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go("/quizzes");
                      }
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
                          currentFolder.detailsMeta,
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
              ...folderQuizzesAsync.when(
                data: (quizzes) => [
                  for (int i = 0; i < quizzes.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    QuizListTile(
                      quiz: quizzes[i],
                      onTap: () => _openQuiz(context, quizzes[i]),
                      onMenuTap: () => showQuizModeSheet(
                        context,
                        quizId: quizzes[i].id,
                        quizTitle: quizzes[i].title,
                        quizMeta: quizzes[i].sheetMeta ?? "",
                      ),
                    ),
                  ],
                ],
                loading: () => [const Center(child: CircularProgressIndicator())],
                error: (error, stackTrace) => [Text("Nie udało się wczytać quizów: $error")],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
