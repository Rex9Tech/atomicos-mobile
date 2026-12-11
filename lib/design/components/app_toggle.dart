// lib/design/components/app_toggle.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../design.dart';

/// Single-source-of-truth neumorphic toggle switch used across the entire app.
///
/// Renders a recessed capsule track paired with a raised circular thumb and
/// haptic click feedback on every platform (iOS & Android), resolving every
/// state from centralized design tokens so light and dark themes share equal
/// tactile depth and >= 3:1 state contrast.
class AppToggle extends StatelessWidget {
  const AppToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.trackColor,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;

  /// Overrides the unselected track surface fill. Defaults to the recessed
  /// theme background so the inset groove contrasts cleanly against card fills.
  final Color? trackColor;

  static const double _trackWidth = 52;
  static const double _trackHeight = 30;
  static const double _thumbSize = 22;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final onColor = activeColor ?? colors.primary;
    final usesPrimaryToken = activeColor == null || activeColor == colors.primary;

    final trackFill = value
        ? Color.alphaBlend(
            onColor.withValues(alpha: colors.isDark ? 0.28 : 0.20),
            colors.background,
          )
        : (trackColor ?? colors.background);

    final trackBorderColor = value
        ? onColor.withValues(alpha: 0.45)
        : colors.border.withValues(alpha: 0.45);

    final thumbDecoration = value
        ? BoxDecoration(
            shape: BoxShape.circle,
            gradient: usesPrimaryToken ? colors.neumoPrimaryGradient() : null,
            color: usesPrimaryToken ? null : onColor,
            boxShadow: usesPrimaryToken
                ? colors.neumoPrimaryShadowSoft
                : colors.neumoShadowSoft,
          )
        : BoxDecoration(
            shape: BoxShape.circle,
            color: colors.neumo,
            border: Border.all(
              color: colors.border.withValues(alpha: 0.45),
              width: 1,
            ),
            boxShadow: colors.neumoShadowSoft,
          );

    return Semantics(
      toggled: value,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(!value);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: _trackWidth,
            minHeight: 44,
          ),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: trackBorderColor, width: 1),
              ),
              child: AppNeumoSurface(
                depth: ENeumoDepth.inset,
                soft: true,
                width: _trackWidth,
                height: _trackHeight,
                radius: 999,
                color: trackFill,
                padding: const EdgeInsets.all(4),
                child: AnimatedAlign(
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  duration: Design.timers.short,
                  curve: Curves.easeOutCubic,
                  child: Container(
                    width: _thumbSize,
                    height: _thumbSize,
                    decoration: thumbDecoration,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
