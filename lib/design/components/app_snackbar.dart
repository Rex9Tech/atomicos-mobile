// lib/design/components/app_snackbar.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import '../design.dart';

/// Soft-UI toast used everywhere (including socket events).
///
/// Renders as a raised [AppNeumoSurface] inside a self-managed [OverlayEntry]
/// with safe disposal guards, replacing `Get.rawSnackbar` (whose internal
/// 200ms swipe-reset timer calls `AnimationController.reset()` after dispose).
class AppSnackbar {
  AppSnackbar._();

  static OverlayEntry? _activeEntry;
  static int _activeGeneration = 0;

  static void dismiss() {
    _activeGeneration++;
    final entry = _activeEntry;
    _activeEntry = null;
    if (entry == null) return;
    try {
      entry.remove();
    } catch (_) {}
  }

  static String _resolveTitle(String? title, String message, String fallback) {
    final clean = title?.trim() ?? '';
    if (clean.isEmpty || clean.toLowerCase() == message.trim().toLowerCase()) {
      return fallback;
    }
    return clean;
  }

  static void error(
    String message, {
    String? title,
    dynamic e,
    StackTrace? stk,
    VoidCallback? onTap,
  }) {
    _logError(message, e, stk);
    _show(
      title: _resolveTitle(title, message, AppLocales.common.error.tr),
      message: message,
      accent: Design.colors.error,
      icon: Design.icons.error,
      onTap: onTap,
    );
  }

  static void success(String message, {String? title, VoidCallback? onTap}) {
    _show(
      title: _resolveTitle(title, message, AppLocales.common.success.tr),
      message: message,
      accent: Design.colors.success,
      icon: Design.icons.check,
      onTap: onTap,
    );
  }

  static void warning(String message, {String? title, VoidCallback? onTap}) {
    _show(
      title: _resolveTitle(title, message, AppLocales.common.warning.tr),
      message: message,
      accent: Design.colors.warning,
      icon: Design.icons.warning,
      onTap: onTap,
    );
  }

  static void info(String message, {String? title, VoidCallback? onTap}) {
    _show(
      title: _resolveTitle(title, message, AppLocales.common.info.tr),
      message: message,
      accent: Design.colors.primary,
      icon: Design.icons.info,
      onTap: onTap,
    );
  }

  static void _show({
    required String title,
    required String message,
    required Color accent,
    required IconData icon,
    Duration? duration,
    VoidCallback? onTap,
  }) {
    final context = Get.context;
    if (context == null || !context.mounted) return;

    final overlay =
        Overlay.maybeOf(context, rootOverlay: true) ??
        Get.key.currentState?.overlay;
    if (overlay == null || !overlay.mounted) return;

    dismiss();
    final generation = _activeGeneration;

    void handleDismissed() {
      if (generation != _activeGeneration) return;
      dismiss();
    }

    final entry = OverlayEntry(
      builder: (overlayContext) => _AppSnackbarBanner(
        title: title,
        message: message,
        accent: accent,
        icon: icon,
        duration: duration ?? Design.timers.snackbar,
        onTap: onTap,
        onDismissed: handleDismissed,
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
  }

  static void _logError(String message, dynamic e, StackTrace? stk) {
    if (Get.testMode) return;

    final buffer = StringBuffer();
    buffer.writeln(
      '═══════════════════════════════════════════════════════════',
    );
    buffer.writeln('❌ ERROR ===> $message');
    buffer.writeln(
      '───────────────────────────────────────────────────────────',
    );

    buffer.writeln('📦 Error ===> $e');
    buffer.writeln('📦 Type ===> ${e.runtimeType}');

    if (stk != null) {
      buffer.writeln(
        '───────────────────────────────────────────────────────────',
      );
      buffer.writeln('📚 Stack Trace:');
      buffer.writeln(stk.toString());
    }

    debugPrint(buffer.toString());
  }
}

class _AppSnackbarBanner extends StatefulWidget {
  const _AppSnackbarBanner({
    required this.title,
    required this.message,
    required this.accent,
    required this.icon,
    required this.duration,
    required this.onDismissed,
    this.onTap,
  });

  final String title;
  final String message;
  final Color accent;
  final IconData icon;
  final Duration duration;
  final VoidCallback onDismissed;
  final VoidCallback? onTap;

  @override
  State<_AppSnackbarBanner> createState() => _AppSnackbarBannerState();
}

class _AppSnackbarBannerState extends State<_AppSnackbarBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  Timer? _autoHideTimer;
  bool _disposed = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, -0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      ),
    );
    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _controller.forward();
    _autoHideTimer = Timer(widget.duration, _dismissAnimated);
  }

  @override
  void dispose() {
    _disposed = true;
    _autoHideTimer?.cancel();
    _autoHideTimer = null;
    _controller.dispose();
    super.dispose();
  }

  void _dismissAnimated() {
    if (_disposed || _closing || !mounted) return;
    _closing = true;
    _autoHideTimer?.cancel();
    _autoHideTimer = null;
    _controller.reverse().then((_) {
      if (!_disposed && mounted) {
        widget.onDismissed();
      }
    });
  }

  void _dismissImmediate() {
    if (_disposed || _closing || !mounted) return;
    _closing = true;
    _autoHideTimer?.cancel();
    _autoHideTimer = null;
    widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final topInset = MediaQuery.paddingOf(context).top;

    return Positioned(
      top: topInset + Design.spacing.sm,
      left: Design.spacing.lg,
      right: Design.spacing.lg,
      child: Material(
        type: MaterialType.transparency,
        child: FadeTransition(
          opacity: _fade,
          child: SlideTransition(
            position: _slide,
            child: Dismissible(
              key: const ValueKey('app_snackbar_banner'),
              direction: DismissDirection.up,
              onDismissed: (_) => _dismissImmediate(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _dismissImmediate();
                  widget.onTap?.call();
                },
                child: AppNeumoSurface(
                  soft: true,
                  radius: Design.spacing.radiusLarge,
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.md,
                    vertical: Design.spacing.md,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppNeumoSurface(
                        circle: true,
                        soft: true,
                        width: 36,
                        height: 36,
                        padding: EdgeInsets.zero,
                        color: Color.alphaBlend(
                          widget.accent.withValues(alpha: 0.14),
                          colors.neumo,
                        ),
                        child: Icon(
                          widget.icon,
                          color: widget.accent,
                          size: Design.spacing.iconMedium,
                        ),
                      ),
                      SizedBox(width: Design.spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.title,
                              style: Design.typo.labelLarge.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: Design.spacing.xs),
                            Text(
                              widget.message,
                              style: Design.typo.bodyMedium.copyWith(
                                color: colors.textPrimary,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
