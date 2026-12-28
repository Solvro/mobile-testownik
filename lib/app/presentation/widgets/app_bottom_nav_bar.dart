import "dart:async";

import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";

import "../../../core/theme/app_colors.dart";
import "../../../core/theme/app_typography.dart";
import "../../../l10n/l10n.dart";

class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({super.key, required this.currentIndex, required this.onSelect});

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final double safeBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      padding: EdgeInsets.only(top: 8, bottom: safeBottom > 0 ? safeBottom + 6 : 12),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.94),
        border: Border(top: BorderSide(color: AppColors.navBorder)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            icon: LucideIcons.bookOpen,
            label: context.l10n.navQuizzes,
            selected: currentIndex == 0,
            onSelect: () => onSelect(0),
          ),
          _NavItem(
            icon: LucideIcons.graduationCap,
            label: context.l10n.navGrades,
            selected: currentIndex == 1,
            onSelect: () => onSelect(1),
          ),
          _NavItem(
            icon: LucideIcons.user,
            label: context.l10n.navAccount,
            selected: currentIndex == 2,
            onSelect: () => onSelect(2),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.selected, required this.onSelect});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        onSelect();
      },
      child: SizedBox(
        width: 96,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 56,
              height: 30,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary.withValues(alpha: 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 20,
                color: selected ? AppColors.navActiveIcon : AppColors.mutedForeground,
                semanticLabel: label,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? AppColors.foreground : AppColors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
