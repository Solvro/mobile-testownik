import "dart:async";

import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";

import "../../../../core/theme/app_colors.dart";
import "../../../../core/theme/app_radii.dart";
import "../../../../core/theme/app_shadows.dart";
import "../../../../core/theme/app_typography.dart";
import "../../../../core/widgets/gradient_scaffold_background.dart";
import "../../../../core/widgets/surface_card.dart";
import "../../domain/entities/quiz.dart";
import "../../domain/entities/quiz_folder.dart";
import "../providers/quizzes_provider.dart";
import "../widgets/archive_banner_tile.dart";
import "../widgets/folder_list_tile.dart";
import "../widgets/quiz_list_tile.dart";
import "../widgets/quiz_mode_sheet.dart";
import "../widgets/recent_quiz_card.dart";

class QuizzesScreen extends ConsumerWidget {
  const QuizzesScreen({super.key});

  void _openQuiz(BuildContext context, Quiz quiz) {
    unawaited(
      context.pushNamed<void>("studyQuiz", pathParameters: {"quizId": quiz.id}, queryParameters: {"title": quiz.title}),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quizzesAsync = ref.watch(quizzesProvider);
    final foldersAsync = ref.watch(quizFoldersProvider);

    return quizzesAsync.when(
      data: (quizzes) => foldersAsync.when(
        data: (folders) => _buildContent(context, quizzes, folders),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text("Nie udało się wczytać folderów: $error")),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text("Nie udało się wczytać quizów: $error")),
    );
  }

  Widget _buildContent(BuildContext context, List<Quiz> quizzes, List<QuizFolder> folders) {
    final recentQuizzes = quizzes.where((quiz) => quiz.isRecent).toList();
    final otherQuizzes = quizzes.where((quiz) => !quiz.isRecent).toList();

    return GradientScaffoldBackground(
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("Quizy", style: AppTypography.headingLg),
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                            border: Border.all(color: AppColors.border),
                            boxShadow: AppShadows.xs,
                          ),
                          child: const Icon(
                            LucideIcons.search,
                            size: 18,
                            color: AppColors.foreground,
                            semanticLabel: "Szukaj quizów",
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: const Icon(
                            LucideIcons.plus,
                            size: 18,
                            color: AppColors.primaryForeground,
                            semanticLabel: "Dodaj quiz",
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text("Ostatnio uczone", style: AppTypography.sectionTitle),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 6),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < recentQuizzes.length; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        RecentQuizCard(
                          quiz: recentQuizzes[i],
                          onTap: () => _openQuiz(context, recentQuizzes[i]),
                          onLongPress: () => showQuizModeSheet(
                            context,
                            quizId: recentQuizzes[i].id,
                            quizTitle: recentQuizzes[i].title,
                            quizMeta:
                                "${recentQuizzes[i].subtitle ?? ""} · ${recentQuizzes[i].masteredPercent ?? 0}% opanowane",
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text("Foldery", style: AppTypography.sectionTitle),
                    const SizedBox(height: 12),
                    SurfaceCard(
                      child: Column(
                        children: [
                          for (int i = 0; i < folders.length; i++)
                            FolderListTile(
                              folder: folders[i],
                              showDivider: i < folders.length - 1,
                              onTap: () => unawaited(
                                context.pushNamed<void>(
                                  "quizFolder",
                                  pathParameters: {"folderId": folders[i].id},
                                  extra: folders[i],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Pozostałe quizy", style: AppTypography.sectionTitle),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                LucideIcons.layers,
                                size: 12,
                                color: AppColors.mutedForeground,
                                semanticLabel: "Fiszki",
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  "Przytrzymaj, by uczyć się fiszkami",
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.captionRegular,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (int i = 0; i < otherQuizzes.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      QuizListTile(
                        quiz: otherQuizzes[i],
                        onTap: () => showQuizModeSheet(
                          context,
                          quizId: otherQuizzes[i].id,
                          quizTitle: otherQuizzes[i].title,
                          quizMeta: otherQuizzes[i].sheetMeta ?? "",
                        ),
                        onMenuTap: () => showQuizModeSheet(
                          context,
                          quizId: otherQuizzes[i].id,
                          quizTitle: otherQuizzes[i].title,
                          quizMeta: otherQuizzes[i].sheetMeta ?? "",
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    const ArchiveBannerTile(subtitle: "3 quizy · usunięte znikają po 30 dniach"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
