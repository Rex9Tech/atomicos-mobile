// lib/design/components/app_ask_button.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design.dart';

/// Unified tactile neumorphic CTA for "Ask about this Atom" / "Ask about this
/// Neuron" across Atom Details, Neuron Details, and the AI workspace.
class AppAskButton extends StatefulWidget {
  const AppAskButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.isExpanded = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool isExpanded;
  final bool compact;

  @override
  State<AppAskButton> createState() => _AppAskButtonState();
}

class _AppAskButtonState extends State<AppAskButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = widget.onTap != null;
    final height = widget.compact ? 44.0 : 50.0;

    final button = GestureDetector(
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          height: height,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? Design.spacing.md : Design.spacing.lg,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: enabled
                  ? [
                      Color.lerp(colors.primary, Colors.white, 0.14)!,
                      colors.primary,
                      Color.lerp(colors.primary, Colors.black, 0.10)!,
                    ]
                  : [
                      colors.textMuted.withValues(alpha: 0.35),
                      colors.textMuted.withValues(alpha: 0.25),
                    ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: enabled ? 0.28 : 0.12),
              width: 1,
            ),
            boxShadow: !enabled
                ? null
                : _pressed
                ? [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.22),
                      offset: const Offset(0, 2),
                      blurRadius: 6,
                    ),
                  ]
                : [
                    BoxShadow(
                      color: colors.primary.withValues(alpha: 0.34),
                      offset: const Offset(0, 6),
                      blurRadius: 16,
                      spreadRadius: -2,
                    ),
                    BoxShadow(
                      color: Colors.white.withValues(alpha: 0.55),
                      offset: const Offset(-2, -2),
                      blurRadius: 6,
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: widget.isExpanded
                ? MainAxisSize.max
                : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: widget.compact ? 22 : 26,
                height: widget.compact ? 22 : 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
                child: Icon(
                  widget.icon ?? Design.icons.sparkles,
                  size: widget.compact ? 13 : 15,
                  color: colors.onPrimary,
                ),
              ),
              SizedBox(width: Design.spacing.xs + 2),
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (widget.compact
                              ? context.typo.labelMedium
                              : context.typo.labelLarge)
                          .copyWith(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return widget.isExpanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}
