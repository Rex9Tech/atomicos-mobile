// lib/design/components/app_empty_state.dart
import 'package:flutter/material.dart';
import 'package:atomicos_mobile/constants/constants.dart';

import '../design.dart';

/// Warm, cohesive empty-state surface for first-time users and quiet lists.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badgeText,
    this.badgeIcon,
    this.primaryLabel,
    this.onPrimaryTap,
    this.primaryIcon,
    this.secondaryLabel,
    this.onSecondaryTap,
    this.compact = false,
    this.framed = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? badgeText;
  final IconData? badgeIcon;
  final String? primaryLabel;
  final VoidCallback? onPrimaryTap;
  final IconData? primaryIcon;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;
  final bool compact;
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final medallionSize = compact ? 48.0 : 60.0;
    final iconSize = compact
        ? Design.spacing.iconMedium
        : Design.spacing.iconLarge;

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        AppNeumoSurface(
          circle: true,
          soft: true,
          width: medallionSize,
          height: medallionSize,
          padding: EdgeInsets.zero,
          color: colors.neumoTinted,
          child: Center(
            child: Icon(icon, size: iconSize, color: colors.primary),
          ),
        ),
        if (badgeText != null && badgeText!.trim().isNotEmpty) ...[
          SizedBox(height: Design.spacing.md),
          AppNeumoSurface(
            depth: ENeumoDepth.inset,
            soft: true,
            radius: 999,
            color: colors.neumoTinted,
            padding: EdgeInsets.symmetric(
              horizontal: Design.spacing.md,
              vertical: Design.spacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (badgeIcon != null) ...[
                  Icon(
                    badgeIcon,
                    size: Design.spacing.iconSmall - 2,
                    color: colors.primary,
                  ),
                  SizedBox(width: Design.spacing.xs),
                ],
                Text(
                  badgeText!,
                  style: context.typo.caption.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: compact ? Design.spacing.md : Design.spacing.lg),
        Text(
          title,
          textAlign: TextAlign.center,
          style: (compact ? context.typo.labelLarge : context.typo.headline4)
              .copyWith(
                fontWeight: FontWeight.w700,
                color: colors.textPrimary,
              ),
        ),
        SizedBox(height: Design.spacing.xs),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            subtitle,
            textAlign: TextAlign.center,
            style: context.typo.bodyMedium.copyWith(
              color: colors.textSecondary,
              height: 1.45,
            ),
          ),
        ),
        if (primaryLabel != null && onPrimaryTap != null) ...[
          SizedBox(height: compact ? Design.spacing.md : Design.spacing.lg),
          AppButton(
            text: primaryLabel,
            icon: primaryIcon,
            isExpanded: true,
            onPressed: onPrimaryTap,
          ),
        ],
        if (secondaryLabel != null && onSecondaryTap != null) ...[
          SizedBox(height: Design.spacing.sm),
          AppButton(
            type: EButtonType.secondary,
            text: secondaryLabel,
            isExpanded: true,
            onPressed: onSecondaryTap,
          ),
        ],
      ],
    );

    if (!framed) return content;

    return AppNeumoSurface(
      radius: Design.spacing.radiusXLarge,
      padding: EdgeInsets.all(
        compact ? Design.spacing.lg : Design.spacing.xl,
      ),
      child: content,
    );
  }
}
