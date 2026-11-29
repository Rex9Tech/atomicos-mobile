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
              Container(
                height: Design.spacing.sm,
                width: 88,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(999),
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
              Container(
                height: Design.spacing.md,
                width: 188,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(
                    Design.spacing.radiusMedium,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                height: Design.spacing.sm,
                width: 132,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(999),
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
  });

  final int itemCount;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      clipBehavior: Clip.hardEdge,
      padding: EdgeInsets.only(
        top: Design.spacing.md,
        bottom: Design.spacing.xxl,
      ),
      itemCount: itemCount,
      separatorBuilder: (_, _) => SizedBox(height: Design.spacing.lg),
      itemBuilder: (_, _) => AppSkeletonCard(height: itemHeight),
    );
  }
}
