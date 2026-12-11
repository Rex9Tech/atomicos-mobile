// lib/design/components/app_neumo_pressable.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design.dart';

/// Tactile wrapper around [AppNeumoSurface] that gives soft-UI cards and
/// icon buttons a subtle press scale and optional haptic click so every tap
/// feels responsive.
class AppNeumoPressable extends StatefulWidget {
  const AppNeumoPressable({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.depth = ENeumoDepth.raised,
    this.radius,
    this.circle = false,
    this.padding,
    this.margin,
    this.color,
    this.width,
    this.height,
    this.soft = false,
    this.alignment,
    this.enableHaptics = true,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final ENeumoDepth depth;
  final double? radius;
  final bool circle;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final double? width;
  final double? height;
  final bool soft;
  final AlignmentGeometry? alignment;
  final bool enableHaptics;
  final String? semanticLabel;

  @override
  State<AppNeumoPressable> createState() => _AppNeumoPressableState();
}

class _AppNeumoPressableState extends State<AppNeumoPressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (widget.onTap == null) return;
    if (widget.enableHaptics) {
      HapticFeedback.selectionClick();
    }
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final activeDepth = (_pressed && enabled && widget.depth == ENeumoDepth.raised)
        ? ENeumoDepth.inset
        : widget.depth;
    final surface = AppNeumoSurface(
      depth: activeDepth,
      radius: widget.radius,
      circle: widget.circle,
      padding: widget.padding,
      margin: widget.margin,
      color: widget.color,
      width: widget.width,
      height: widget.height,
      soft: widget.soft,
      alignment: widget.alignment,
      child: enabled
          ? widget.child
          : Opacity(opacity: 0.55, child: widget.child),
    );

    return Semantics(
      button: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        onTap: enabled ? _handleTap : null,
        onLongPress: widget.onLongPress == null
            ? null
            : () {
                _setPressed(false);
                widget.onLongPress!();
              },
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: Design.timers.short,
          curve: Curves.easeOutCubic,
          child: surface,
        ),
      ),
    );
  }
}
