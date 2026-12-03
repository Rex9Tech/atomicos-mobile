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
        child: AppNeumoSurface(
          radius: 999,
          depth: (_pressed && enabled)
              ? ENeumoDepth.inset
              : ENeumoDepth.raised,
          height: height,
          padding: const EdgeInsets.all(4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: EdgeInsets.symmetric(
              horizontal:
                  widget.compact ? Design.spacing.md : Design.spacing.lg,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: enabled
                  ? colors.primary.withValues(alpha: _pressed ? 0.18 : 0.12)
                  : colors.textMuted.withValues(alpha: 0.08),
              border: Border.all(
                color: enabled
                    ? colors.primary.withValues(alpha: _pressed ? 0.40 : 0.28)
                    : colors.border.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: widget.isExpanded
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: widget.compact ? 24 : 28,
                  height: widget.compact ? 24 : 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: enabled
                        ? colors.primary.withValues(alpha: 0.18)
                        : colors.textMuted.withValues(alpha: 0.12),
                  ),
                  child: Icon(
                    widget.icon ?? Design.icons.sparkles,
                    size: widget.compact ? 14 : 16,
                    color: enabled ? colors.primary : colors.textMuted,
                  ),
                ),
                SizedBox(width: Design.spacing.xs + 3),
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
                              color: enabled
                                  ? colors.primary
                                  : colors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return widget.isExpanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }
}
