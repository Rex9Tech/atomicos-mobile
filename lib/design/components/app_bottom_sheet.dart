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

    if (maxHeightFraction != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * maxHeightFraction!,
        ),
        child: content,
      );
    }

    content = SafeArea(top: false, child: content);

    if (avoidKeyboard) {
      content = AnimatedPadding(
        duration: Design.timers.short,
        curve: Design.timers.easeInOut,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: content,
      );
    }

    return Container(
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
  }
}
