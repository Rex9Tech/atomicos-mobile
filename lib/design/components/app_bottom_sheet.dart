// lib/design/components/app_bottom_sheet.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Flush neumorphic bottom sheet container matching the active theme surface
/// without bright outer highlights over modal scrims.
///
/// Always present modal bottom sheets via [AppBottomSheet.show] so safe-area
/// insets, shadow-safe scrolling, keyboard avoidance, and route styling stay
/// single-source-of-truth across the app.
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.child,
    this.padding,
    this.showHandle = true,
    this.maxHeightFraction,
    this.avoidKeyboard = false,
    this.scrollable = false,
    this.physics = const BouncingScrollPhysics(),
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool showHandle;
  final double? maxHeightFraction;
  final bool avoidKeyboard;
  final bool scrollable;
  final ScrollPhysics physics;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;
  final CrossAxisAlignment crossAxisAlignment;

  /// Canonical single-source-of-truth launcher for all modal bottom sheets.
  static Future<T?> show<T>({
    required Widget child,
    EdgeInsetsGeometry? padding,
    bool showHandle = true,
    double? maxHeightFraction,
    bool avoidKeyboard = false,
    bool scrollable = false,
    ScrollPhysics physics = const BouncingScrollPhysics(),
    ScrollViewKeyboardDismissBehavior keyboardDismissBehavior =
        ScrollViewKeyboardDismissBehavior.manual,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.stretch,
    bool isScrollControlled = true,
    bool isDismissible = true,
    bool enableDrag = true,
    bool ignoreSafeArea = true,
    Color? barrierColor,
    Duration? enterBottomSheetDuration,
    Duration? exitBottomSheetDuration,
    String? routeName,
  }) {
    final sheetChild = child is AppBottomSheet
        ? child
        : AppBottomSheet(
            padding: padding,
            showHandle: showHandle,
            maxHeightFraction: maxHeightFraction,
            avoidKeyboard: avoidKeyboard,
            scrollable: scrollable,
            physics: physics,
            keyboardDismissBehavior: keyboardDismissBehavior,
            crossAxisAlignment: crossAxisAlignment,
            child: child,
          );

    return Get.bottomSheet<T>(
      sheetChild,
      backgroundColor: Colors.transparent,
      isScrollControlled: isScrollControlled,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      ignoreSafeArea: ignoreSafeArea,
      barrierColor: barrierColor,
      enterBottomSheetDuration: enterBottomSheetDuration,
      exitBottomSheetDuration: exitBottomSheetDuration,
      settings: routeName != null ? RouteSettings(name: routeName) : null,
    );
  }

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
    final resolvedPadding = (padding ?? EdgeInsets.all(Design.spacing.lg))
        .resolve(Directionality.of(context));

    final platformView = View.maybeOf(context);
    final physicalTopPadding = platformView != null
        ? platformView.padding.top / platformView.devicePixelRatio
        : 0.0;
    final topInset = [
      media.viewPadding.top,
      media.padding.top,
      physicalTopPadding,
    ].reduce((a, b) => a > b ? a : b);

    final physicalBottomPadding = platformView != null
        ? platformView.padding.bottom / platformView.devicePixelRatio
        : 0.0;
    final bottomSafeInset = rawKeyboardInset == 0
        ? [
            media.viewPadding.bottom,
            media.padding.bottom,
            physicalBottomPadding,
          ].reduce((a, b) => a > b ? a : b)
        : 0.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final effectiveBottomPadding = resolvedPadding.bottom + bottomSafeInset;
        final scrollTopPadding = resolvedPadding.top < Design.spacing.sm
            ? Design.spacing.sm
            : resolvedPadding.top;
        final scrollBottomPadding =
            (resolvedPadding.bottom < Design.spacing.sm
                ? Design.spacing.sm
                : resolvedPadding.bottom) +
            bottomSafeInset;
        final bodyWidget = scrollable
            ? AppScrollView(
                physics: physics,
                keyboardDismissBehavior: keyboardDismissBehavior,
                padding: EdgeInsets.fromLTRB(
                  resolvedPadding.left,
                  scrollTopPadding,
                  resolvedPadding.right,
                  scrollBottomPadding,
                ),
                child: child,
              )
            : Padding(
                padding: EdgeInsets.fromLTRB(
                  resolvedPadding.left,
                  resolvedPadding.top,
                  resolvedPadding.right,
                  effectiveBottomPadding,
                ),
                child: child,
              );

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
              child: bodyWidget,
            ),
          ],
        );

        final effectiveFraction =
            maxHeightFraction ?? (avoidKeyboard ? 0.90 : 0.92);
        final boundedHeight = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : media.size.height;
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
          child: AnimatedSize(
            duration: Design.timers.short,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: content,
          ),
        );

        content = MediaQuery.removePadding(
          context: context,
          removeBottom: true,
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
