// lib/design/components/app_send_button.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';

/// Single-source circular paper-plane send button shared across composers and
/// the Voice Command sheet.
class AppSendButton extends StatelessWidget {
  const AppSendButton({
    super.key,
    this.onPressed,
    this.enabled = true,
    this.size = 44,
    this.iconSize = 18,
    this.semanticLabel,
  });

  final VoidCallback? onPressed;
  final bool enabled;
  final double size;
  final double iconSize;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final isActive = enabled && onPressed != null;
    final label = semanticLabel ?? AppLocales.ai.send.tr;

    final Widget child = isActive
        ? Semantics(
            key: const ValueKey(true),
            button: true,
            enabled: true,
            label: label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.lightImpact();
                onPressed!();
              },
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: colors.neumoPrimaryGradient(),
                  boxShadow: colors.neumoPrimaryShadowSoft,
                ),
                child: Icon(
                  Design.icons.send,
                  size: iconSize,
                  color: colors.onPrimary,
                ),
              ),
            ),
          )
        : Semantics(
            key: const ValueKey(false),
            button: true,
            enabled: false,
            label: label,
            child: AppNeumoSurface(
              circle: true,
              soft: true,
              width: size,
              height: size,
              padding: EdgeInsets.zero,
              child: Icon(
                Design.icons.send,
                size: iconSize,
                color: colors.textMuted,
              ),
            ),
          );

    return AnimatedSwitcher(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
