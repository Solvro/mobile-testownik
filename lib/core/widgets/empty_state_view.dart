import "dart:async";
import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "../theme/app_colors.dart";
import "../theme/app_radii.dart";
import "../theme/app_spacing.dart";
import "../theme/app_typography.dart";

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({required this.icon, required this.message, super.key, this.actionLabel, this.onAction});

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
         Icon(
          icon,
          size: 32,
          color: AppColors.mutedForeground,
          semanticLabel: message,
          ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              message,
              style: AppTypography.bodySm.copyWith(color: AppColors.mutedForeground),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.xl),
              OutlinedButton(
                onPressed: () {
                  onAction!();
                  unawaited(HapticFeedback.lightImpact());
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.foreground,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.lg)),
                ),
                child: Text(actionLabel!, style: AppTypography.labelSm),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
