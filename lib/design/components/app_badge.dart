// lib/design/components/app_badge.dart
import 'package:flutter/material.dart';
import '../design.dart';

class AppBadge extends StatefulWidget {
  const AppBadge({
    super.key,
    required this.text,
    this.type = EBadgeVariant.info,
    this.icon,
    this.onTap,
  });

  final String text;
  final EBadgeVariant type;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  State<AppBadge> createState() => _AppBadgeState();
}

class _AppBadgeState extends State<AppBadge> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Color bg;
    Color fg;
    Border? border;
    List<BoxShadow>? shadows;

    switch (widget.type) {
      case EBadgeVariant.neon:
      case EBadgeVariant.primary:
        bg = _isPressed ? colors.primary : colors.neumoTinted;
        fg = _isPressed ? colors.onPrimary : colors.primary;
        shadows = _isPressed
            ? colors.neumoPrimaryShadowSoft
            : colors.neumoShadowSoft;
        break;
      case EBadgeVariant.secondary:
      case EBadgeVariant.defaultVariant:
        bg = _isPressed
            ? colors.secondary
            : Color.alphaBlend(
                colors.secondary.withValues(alpha: 0.14),
                colors.neumo,
              );
        fg = _isPressed ? colors.onSecondary : colors.secondary;
        break;
      case EBadgeVariant.success:
        bg = Color.alphaBlend(
          Design.colors.success.withValues(alpha: 0.14),
          colors.neumo,
        );
        fg = Design.colors.success;
        break;
      case EBadgeVariant.warning:
        bg = Color.alphaBlend(
          Design.colors.warning.withValues(alpha: 0.14),
          colors.neumo,
        );
        fg = Design.colors.warning;
        break;
      case EBadgeVariant.error:
        bg = Color.alphaBlend(
          Design.colors.error.withValues(alpha: 0.14),
          colors.neumo,
        );
        fg = Design.colors.error;
        break;
      case EBadgeVariant.info:
        bg = Color.alphaBlend(
          colors.primary.withValues(alpha: 0.14),
          colors.neumo,
        );
        fg = colors.primary;
        break;
    }

    final badgeContent = AnimatedContainer(
      duration: Design.timers.short,
      curve: Curves.easeOut,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        border: border,
        boxShadow: shadows,
        borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.icon != null) ...[
            Icon(widget.icon, size: AppFontSizes.bodyMedium, color: fg),
            SizedBox(width: Design.spacing.xs),
          ],
          Flexible(
            child: Text(
              widget.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Design.typo.caption.copyWith(
                color: fg,
                fontWeight: AppFontWeights.semiBold,
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.onTap == null) {
      return badgeContent;
    }

    return AnimatedScale(
      scale: _isPressed ? 0.95 : 1.0,
      duration: Design.timers.short,
      curve: Curves.easeOut,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          onHighlightChanged: (highlighted) {
            setState(() => _isPressed = highlighted);
          },
          borderRadius: BorderRadius.circular(Design.spacing.radiusSmall),
          child: badgeContent,
        ),
      ),
    );
  }
}
