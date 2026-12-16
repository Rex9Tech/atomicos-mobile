// lib/design/components/app_bottom_sheet.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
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
    final rawKeyboardInset = media.viewInsets.bottom;
    // GetX's GetModalBottomSheetRoute already wraps its child in
    // Padding(bottom: MediaQuery.viewInsets.bottom), so adding viewInsets again
    // shifts the sheet off the top of the screen when the keyboard opens.
    final routeAlreadyPadsKeyboard =
        ModalRoute.of(context) is GetModalBottomSheetRoute;
    final keyboardInset =
        (avoidKeyboard && !routeAlreadyPadsKeyboard) ? rawKeyboardInset : 0.0;
    final topRadius = Radius.circular(Design.spacing.radiusXLarge);
    final borderRadius = BorderRadius.vertical(top: topRadius);
    final contentPadding = padding ?? EdgeInsets.all(Design.spacing.lg);

    return LayoutBuilder(
      builder: (context, constraints) {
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

        final effectiveFraction =
            maxHeightFraction ?? (avoidKeyboard ? 0.90 : null);
        if (effectiveFraction != null) {
          final boundedHeight = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : media.size.height;
          final platformView = View.maybeOf(context);
          final physicalTopPadding = platformView != null
              ? platformView.padding.top / platformView.devicePixelRatio
              : 0.0;
          final topInset = [
            media.viewPadding.top,
            media.padding.top,
            physicalTopPadding,
          ].reduce((a, b) => a > b ? a : b);
          final availableAboveKeyboard =
              boundedHeight - keyboardInset - topInset - 16;
          final capHeight = media.size.height * effectiveFraction;
          final upperBound = availableAboveKeyboard < capHeight
              ? availableAboveKeyboard
              : capHeight;
          final maxHeight = upperBound < 120.0
              ? (boundedHeight < 120.0 ? boundedHeight : 120.0)
              : upperBound;

          content = ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: content,
          );
        }

        content = SafeArea(
          top: false,
          bottom: rawKeyboardInset == 0,
          child: MediaQuery.removeViewInsets(
            context: context,
            removeBottom: true,
            child: content,
          ),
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
                color: Colors.black.withValues(
                  alpha: colors.isDark ? 0.45 : 0.14,
                ),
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

        if (keyboardInset == 0) return TapRegionSurface(child: sheet);

        return TapRegionSurface(
          child: AnimatedPadding(
            duration: Design.timers.short,
            curve: Design.timers.easeInOut,
            padding: EdgeInsets.only(bottom: keyboardInset),
            child: sheet,
          ),
        );
      },
    );
  }
}
