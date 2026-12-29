import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";

import "../../../../core/theme/app_colors.dart";
import "../../../../core/theme/app_radii.dart";
import "../../../../core/theme/app_typography.dart";
import "../../domain/folder.dart";

class FolderListTile extends StatelessWidget {
  const FolderListTile({super.key, required this.folder, required this.showDivider, required this.onTap});

  final Folder folder;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        unawaited(HapticFeedback.lightImpact());
        onTap();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: showDivider ? Border(bottom: BorderSide(color: AppColors.divider)) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(AppRadii.md)),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons.folder,
                size: 18,
                color: AppColors.accentForeground,
                semanticLabel: "Folder",
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(folder.name, style: AppTypography.label),
                  Text(
                    "Quizy: ${folder.quizzesCount} · Podfoldery: ${folder.subfoldersCount}",
                    style: AppTypography.captionRegular,
                  ),
                ],
              ),
            ),
            const Icon(LucideIcons.chevronRight, size: 18, color: AppColors.mutedForeground, semanticLabel: "Otwórz"),
          ],
        ),
      ),
    );
  }
}
