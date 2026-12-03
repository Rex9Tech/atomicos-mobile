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
    final height = widget.compact ? 44.0 : 52.0;
    final orbSize = widget.compact ? 26.0 : 32.0;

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
        scale: (_pressed && enabled) ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AppNeumoSurface(
          radius: 999,
          depth: (_pressed && enabled)
              ? ENeumoDepth.inset
              : ENeumoDepth.raised,
          height: height,
          padding: EdgeInsets.zero,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              widget.compact ? 8 : 10,
              0,
              widget.compact ? 14 : 16,
              0,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: enabled
                    ? colors.primary.withValues(alpha: _pressed ? 0.42 : 0.24)
                    : colors.border.withValues(alpha: 0.3),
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
                  width: orbSize,
                  height: orbSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: enabled
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color.lerp(colors.primary, Colors.white, 0.16)!,
                              colors.primary,
                            ],
                          )
                        : null,
                    color: enabled
                        ? null
                        : colors.textMuted.withValues(alpha: 0.2),
                    boxShadow: enabled
                        ? [
                            BoxShadow(
                              color: colors.primary.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    widget.icon ?? Design.icons.sparkles,
                    size: widget.compact ? 14 : 16,
                    color: enabled ? colors.onPrimary : colors.textMuted,
                  ),
                ),
                SizedBox(width: Design.spacing.sm + 2),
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
                                  ? colors.textPrimary
                                  : colors.textMuted,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                  ),
                ),
                if (widget.isExpanded) ...[
                  SizedBox(width: Design.spacing.sm),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: enabled
                        ? colors.primary.withValues(alpha: 0.85)
                        : colors.textMuted,
                  ),
                ],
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
