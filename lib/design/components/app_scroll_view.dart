// lib/design/components/app_scroll_view.dart
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Clips scrolled content only along its scroll axis while allowing outer
/// neumorphic shadows on the cross axis to bleed naturally into page or
/// modal padding instead of getting sliced flush against card edges.
class ShadowSafeScrollClip extends StatelessWidget {
  const ShadowSafeScrollClip({
    super.key,
    required this.child,
    this.scrollDirection = Axis.vertical,
  });

  final Widget child;
  final Axis scrollDirection;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      clipper: _CrossAxisUnclippedRectClipper(scrollDirection: scrollDirection),
      child: child,
    );
  }
}

class _CrossAxisUnclippedRectClipper extends CustomClipper<Rect> {
  const _CrossAxisUnclippedRectClipper({required this.scrollDirection});

  final Axis scrollDirection;

  static const double _shadowOverhang = 10000;

  @override
  Rect getClip(Size size) {
    if (scrollDirection == Axis.horizontal) {
      return Rect.fromLTRB(
        0,
        -_shadowOverhang,
        size.width,
        size.height + _shadowOverhang,
      );
    }
    return Rect.fromLTRB(
      -_shadowOverhang,
      0,
      size.width + _shadowOverhang,
      size.height,
    );
  }

  @override
  bool shouldReclip(_CrossAxisUnclippedRectClipper oldClipper) =>
      oldClipper.scrollDirection != scrollDirection;
}

/// Shadow-safe drop-in replacement for [SingleChildScrollView].
///
/// Renders [SingleChildScrollView] with `clipBehavior: Clip.none` inside a
/// [ShadowSafeScrollClip] so raised neumorphic card shadows are never cut off
/// along the scroll container's cross-axis viewport edges.
class AppScrollView extends StatelessWidget {
  const AppScrollView({
    super.key,
    required this.child,
    this.scrollDirection = Axis.vertical,
    this.reverse = false,
    this.padding,
    this.primary,
    this.physics,
    this.controller,
    this.dragStartBehavior = DragStartBehavior.start,
    this.keyboardDismissBehavior,
  });

  final Widget child;
  final Axis scrollDirection;
  final bool reverse;
  final EdgeInsetsGeometry? padding;
  final bool? primary;
  final ScrollPhysics? physics;
  final ScrollController? controller;
  final DragStartBehavior dragStartBehavior;
  final ScrollViewKeyboardDismissBehavior? keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) {
    final resolvedDismiss = keyboardDismissBehavior ??
        (scrollDirection == Axis.vertical
            ? ScrollViewKeyboardDismissBehavior.onDrag
            : ScrollViewKeyboardDismissBehavior.manual);
    return ShadowSafeScrollClip(
      scrollDirection: scrollDirection,
      child: SingleChildScrollView(
        scrollDirection: scrollDirection,
        reverse: reverse,
        padding: padding,
        primary: primary,
        physics: physics,
        controller: controller,
        dragStartBehavior: dragStartBehavior,
        clipBehavior: Clip.none,
        keyboardDismissBehavior: resolvedDismiss,
        child: child,
      ),
    );
  }
}
