// lib/design/components/app_bottom_sheet.dart
import 'package:flutter/material.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Flush neumorphic bottom sheet container matching the active theme surface
/// without bright outer highlights over modal scrims.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.child,
    this.padding,
    this.showHandle = true,
    this.maxHeightFraction,
    this.avoidKeyboard = false,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool showHandle;
  final double? maxHeightFraction;
  final bool avoidKeyboard;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final media = MediaQuery.of(context);
    final keyboardInset = avoidKeyboard ? media.viewInsets.bottom : 0.0;
    final topRadius = Radius.circular(Design.spacing.radiusXLarge);
    final borderRadius = BorderRadius.vertical(top: topRadius);
    final contentPadding = padding ?? EdgeInsets.all(Design.spacing.lg);

    Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        if (showHandle)
          Padding(
            padding: EdgeInsets.only(
              top: Design.spacing.md,
              bottom: Design.spacing.xs,
            ),
            child: const AppHandleBar(),
          ),
        Flexible(
          fit: FlexFit.loose,
          child: Padding(
            padding: contentPadding,
            child: child,
          ),
        ),
      ],
    );

    final effectiveFraction = maxHeightFraction ?? (avoidKeyboard ? 0.90 : null);
    if (effectiveFraction != null) {
      final availableAboveKeyboard =
          media.size.height - keyboardInset - media.padding.top - 24;
      final capHeight = media.size.height * effectiveFraction;
      final maxHeight = availableAboveKeyboard < 180.0
          ? 180.0
          : (availableAboveKeyboard < capHeight
                ? availableAboveKeyboard
                : capHeight);

      content = ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: content,
      );
    }

    content = SafeArea(
      top: false,
      bottom: keyboardInset == 0,
      child: content,
    );

    final sheet = Container(
      decoration: BoxDecoration(
        color: colors.neumo,
        borderRadius: borderRadius,
        border: Border(
          top: BorderSide(
            color: colors.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: 0.7),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: colors.isDark ? 0.45 : 0.14),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: content,
      ),
    );

    if (!avoidKeyboard) return sheet;

    return AnimatedPadding(
      duration: Design.timers.short,
      curve: Design.timers.easeInOut,
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: sheet,
    );
  }
}
