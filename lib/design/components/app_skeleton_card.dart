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

        return AppNeumoSurface(
          height: widget.height,
          radius: Design.spacing.radiusXLarge,
          padding: EdgeInsets.all(Design.spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              SizedBox(height: Design.spacing.md),
              Container(
                height: Design.spacing.md,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(
                    Design.spacing.radiusMedium,
                  ),
                ),
              ),
              SizedBox(height: Design.spacing.sm),
              FractionallySizedBox(
                widthFactor: 0.72,
                child: Container(
                  height: Design.spacing.md,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(
                      Design.spacing.radiusMedium,
                    ),
                  ),
                ),
              ),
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
  });

  final int itemCount;
  final double itemHeight;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ShadowSafeScrollClip(
      child: ListView.separated(
        clipBehavior: Clip.none,
        padding: padding ??
            EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              Design.spacing.xxl,
            ),
        itemCount: itemCount,
        separatorBuilder: (_, _) => SizedBox(height: Design.spacing.lg),
        itemBuilder: (_, _) => AppSkeletonCard(height: itemHeight),
      ),
    );
  }
}
