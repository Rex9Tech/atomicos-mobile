// lib/design/components/app_skeleton_card.dart
import 'package:flutter/material.dart';

import '../design.dart';

/// Soft pulsing neumorphic placeholder card used while lists or details load.
class AppSkeletonCard extends StatefulWidget {
  const AppSkeletonCard({super.key, this.height = 128});

  final double height;

  @override
  State<AppSkeletonCard> createState() => _AppSkeletonCardState();
}

class _AppSkeletonCardState extends State<AppSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final alpha = 0.45 + (_pulse.value * 0.45);
        final barColor = colors.divider.withValues(alpha: alpha);
        final isCompact = widget.height < 96;
        final isSingleLine = widget.height < 64;
        final resolvedPadding = isCompact
            ? EdgeInsets.symmetric(
                horizontal: Design.spacing.md,
                vertical: Design.spacing.xs,
              )
            : EdgeInsets.all(Design.spacing.lg);

        return AppNeumoSurface(
          height: widget.height,
          radius: Design.spacing.radiusXLarge,
          padding: resolvedPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: isCompact
                ? MainAxisAlignment.center
                : MainAxisAlignment.start,
            children: [
              FractionallySizedBox(
                widthFactor: 0.32,
                child: Container(
                  height: Design.spacing.sm,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              if (!isSingleLine) ...[
                SizedBox(height: isCompact ? Design.spacing.xs : Design.spacing.sm),
                FractionallySizedBox(
                  widthFactor: 0.72,
                  child: Container(
                    height: isCompact ? Design.spacing.sm : Design.spacing.md,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(
                        Design.spacing.radiusMedium,
                      ),
                    ),
                  ),
                ),
              ],
              if (!isCompact) ...[
                const Spacer(),
                FractionallySizedBox(
                  widthFactor: 0.48,
                  child: Container(
                    height: Design.spacing.sm,
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Reusable vertical list of pulsing [AppSkeletonCard] placeholders.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.itemCount = 3,
    this.itemHeight = 128,
    this.padding,
    this.shrinkWrap,
  });

  final int itemCount;
  final double itemHeight;
  final EdgeInsetsGeometry? padding;
  final bool? shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final shouldShrinkWrap = shrinkWrap ?? !constraints.hasBoundedHeight;
        final resolvedPadding = padding ??
            (shouldShrinkWrap
                ? EdgeInsets.zero
                : EdgeInsets.fromLTRB(
                    Design.spacing.screenPadding,
                    Design.spacing.md,
                    Design.spacing.screenPadding,
                    Design.spacing.xxl,
                  ));
        final spacing = shouldShrinkWrap ? Design.spacing.sm : Design.spacing.lg;

        return ShadowSafeScrollClip(
          child: ListView.separated(
            clipBehavior: Clip.none,
            shrinkWrap: shouldShrinkWrap,
            physics: shouldShrinkWrap
                ? const NeverScrollableScrollPhysics()
                : null,
            padding: resolvedPadding,
            itemCount: itemCount,
            separatorBuilder: (_, _) => SizedBox(height: spacing),
            itemBuilder: (_, _) => AppSkeletonCard(height: itemHeight),
          ),
        );
      },
    );
  }
}
