import "package:flutter/material.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";

import "../../l10n/l10n.dart";
import "../theme/app_colors.dart";
import "../theme/app_radii.dart";
import "../theme/app_spacing.dart";
import "../theme/app_typography.dart";

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({required this.message, required this.onRetry, super.key, this.retryLabel});

  final String message;
  final VoidCallback onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.triangleAlert, size: 32, color: AppColors.destructive),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              style: AppTypography.bodyMd.copyWith(color: AppColors.foreground),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(LucideIcons.rotateCw, size: 18),
              label: Text(retryLabel ?? context.l10n.actionRetry, style: AppTypography.labelSm),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.primaryForeground,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg)),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
