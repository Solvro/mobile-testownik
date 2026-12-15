import "package:flutter/material.dart";

import "../theme/app_colors.dart";
import "../theme/app_radii.dart";
import "../theme/app_spacing.dart";
import "surface_card.dart";

class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({required this.child, super.key, this.duration = const Duration(milliseconds: 1100)});

  final Widget child;
  final Duration duration;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration)
    ..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOut.transform(_controller.value);
        return ColorFiltered(
          colorFilter: ColorFilter.mode(
            Color.lerp(AppColors.secondary, AppColors.muted, t) ?? AppColors.secondary,
            BlendMode.modulate,
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class TextLineSkeleton extends StatelessWidget {
  const TextLineSkeleton({super.key, this.width = 160, this.height = 14, this.borderRadius = AppRadii.sm});

  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(borderRadius)),
      ),
    );
  }
}

class ListTileSkeleton extends StatelessWidget {
  const ListTileSkeleton({super.key, this.hasTrailing = true});

  final bool hasTrailing;

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: SurfaceCard(
        borderRadius: AppRadii.lg,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadii.md)),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: const [
                  _SkeletonBar(widthFactor: 0.65, height: 15),
                  SizedBox(height: AppSpacing.xs2),
                  _SkeletonBar(widthFactor: 0.4, height: 12),
                ],
              ),
            ),
            if (hasTrailing) ...[
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadii.sm)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class RecentQuizCardSkeleton extends StatelessWidget {
  const RecentQuizCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: SurfaceCard(
        borderRadius: AppRadii.xxl,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const _SkeletonBar(widthFactor: 0.75, height: 18),
            const SizedBox(height: AppSpacing.md),
            const _SkeletonBar(widthFactor: 0.45, height: 13),
            const SizedBox(height: AppSpacing.xl),
            Container(
              height: 8,
              width: double.infinity,
              decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadii.full)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.widthFactor, required this.height});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(AppRadii.sm)),
      ),
    );
  }
}
