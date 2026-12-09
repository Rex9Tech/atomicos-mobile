// lib/design/components/app_tab_bar.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Descriptor for a single segment inside [AppTabBar].
class AppTabItem<T> {
  const AppTabItem({
    required this.value,
    required this.label,
    this.badgeCount,
    this.showDot = false,
  });

  final T value;
  final String label;
  final int? badgeCount;
  final bool showDot;
}

/// Reusable neumorphic segmented tab bar with a recessed track and raised active tab.
class AppTabBar<T> extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.radius,
  });

  final List<AppTabItem<T>> items;
  final T value;
  final ValueChanged<T> onChanged;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typo = context.typo;
    final trackRadius = radius ?? Design.spacing.radiusLarge;
    final innerRadius = trackRadius >= 100
        ? trackRadius
        : (trackRadius - 4)
              .clamp(Design.spacing.radiusSmall, trackRadius)
              .toDouble();

    return AppNeumoSurface(
      depth: ENeumoDepth.inset,
      radius: trackRadius,
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) SizedBox(width: Design.spacing.xs),
            Expanded(
              child: _AppTabSegment<T>(
                item: items[i],
                isActive: items[i].value == value,
                radius: innerRadius,
                colors: colors,
                typo: typo,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(items[i].value);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AppTabSegment<T> extends StatelessWidget {
  const _AppTabSegment({
    required this.item,
    required this.isActive,
    required this.radius,
    required this.colors,
    required this.typo,
    required this.onTap,
  });

  final AppTabItem<T> item;
  final bool isActive;
  final double radius;
  final AppThemeContextColors colors;
  final AppThemeContextTypography typo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeCount = item.badgeCount;
    final hasBadge = badgeCount != null && badgeCount > 0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: Design.timers.short,
        padding: EdgeInsets.symmetric(vertical: Design.spacing.sm),
        decoration: BoxDecoration(
          color: isActive
              ? Color.alphaBlend(
                  colors.primary.withValues(alpha: 0.16),
                  colors.neumo,
                )
              : Colors.transparent,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: isActive ? colors.neumoShadowSoft : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: typo.labelMedium.copyWith(
                  color: isActive ? colors.primary : colors.textSecondary,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
            if (hasBadge) ...[
              SizedBox(width: Design.spacing.xs),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: Design.spacing.xs,
                  vertical: 1,
                ),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(
                    Design.spacing.radiusMedium,
                  ),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  maxLines: 1,
                  style: typo.labelMedium.copyWith(
                    color: colors.onPrimary,
                    fontSize: AppFontSizes.labelSmall,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                ),
              ),
            ] else if (item.showDot) ...[
              SizedBox(width: Design.spacing.xs),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
