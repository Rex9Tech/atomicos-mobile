// lib/design/components/app_loading.dart
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';

// ===== ENUMS =====

enum LoadingSize {
  small(20),
  medium(32),
  large(48),
  xlarge(64);

  const LoadingSize(this.value);
  final double value;
}

/// Loading animation variants.
/// - [circular] - OS-adaptive spinner (default for global overlay & general use)
/// - [dots]     - Animated 3-dot bounce (used in AI thinking bubble)
/// - [pulse]    - Radial pulse glow (used on Splash screen)
enum LoadingType { circular, dots, pulse }

// ===== WIDGET =====

class AppLoading extends StatelessWidget {
  const AppLoading({
    super.key,
    this.size = LoadingSize.medium,
    this.color,
    this.strokeWidth,
    this.type = LoadingType.circular,
  });

  final LoadingSize size;
  final Color? color;
  final double? strokeWidth;
  final LoadingType type;

  // ===== GLOBAL LOADING STATE =====
  // Overlay Mode (Modal / Screen-blocking)
  static final RxBool isGlobalLoading = false.obs;
  static final RxnString globalLoadingMessage = RxnString();
  static int _activeOverlayCount = 0;

  // Inline Mode (Non-blocking top linear indicator)
  static final RxBool isGlobalInlineLoading = false.obs;
  static int _activeInlineCount = 0;

  /// Shows blocking full-screen overlay (e.g. checkout, auth, delete).
  static void show([String? message]) => showOverlay(message);
  static void showOverlay([String? message]) {
    _activeOverlayCount++;
    _applyState(() {
      // A matching hide may already have run (request finished before the
      // deferred retry below) - never resurrect a cleared overlay.
      if (_activeOverlayCount <= 0) return;
      globalLoadingMessage.value = message;
      isGlobalLoading.value = true;
    });
  }

  /// Hides blocking full-screen overlay.
  static void hide() => hideOverlay();
  static void hideOverlay() {
    if (_activeOverlayCount > 0) _activeOverlayCount--;
    if (_activeOverlayCount <= 0) {
      _activeOverlayCount = 0;
      _applyState(() {
        // A newer show is active - keep its overlay up.
        if (_activeOverlayCount > 0) return;
        isGlobalLoading.value = false;
        globalLoadingMessage.value = null;
      });
    }
  }

  static void showInline() {
    _activeInlineCount++;
    _applyState(() => isGlobalInlineLoading.value = true);
  }

  /// Hides non-blocking top progress indicator.
  static void hideInline() {
    if (_activeInlineCount > 0) _activeInlineCount--;
    if (_activeInlineCount <= 0) {
      _activeInlineCount = 0;
      _applyState(() => isGlobalInlineLoading.value = false);
    }
  }

  static void reset() {
    _activeOverlayCount = 0;
    _activeInlineCount = 0;
    _applyState(() {
      isGlobalLoading.value = false;
      isGlobalInlineLoading.value = false;
      globalLoadingMessage.value = null;
    });
  }

  /// Applies a loading-state update without ever letting an Rx notification
  /// escape. Setting an Rx during a build phase trips flutter's
  /// "markNeedsBuild during build" guard; if that happens the same (guarded)
  /// update is retried after the frame, so the counter and the overlay can
  /// never wedge apart - a stuck overlay blocks the whole app.
  static void _applyState(VoidCallback apply) {
    try {
      apply();
    } catch (error) {
      debugPrint('AppLoading: deferred state update ($error)');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          apply();
        } catch (_) {}
      });
    }
  }

  /// Mounts a transparent gesture barrier during blocking calls and a subtle
  /// top progress indicator at the app root without flashing a full-screen scrim.
  /// Use as `GetMaterialApp(builder: AppLoading.builder)`.
  static Widget builder(BuildContext context, Widget? child) {
    return Stack(
      children: [
        ?child,
        // Subtle top progress bar for both inline and blocking requests.
        Obx(() {
          if (isGlobalInlineLoading.value || isGlobalLoading.value) {
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: SafeArea(
                  bottom: false,
                  child: LinearProgressIndicator(
                    minHeight: 2.5,
                    backgroundColor: Colors.transparent,
                    color: context.colors.primary,
                  ),
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }),
        // Transparent gesture barrier to prevent duplicate/race taps while a
        // blocking call is in flight, without blinding the screen.
        Obx(() {
          if (!isGlobalLoading.value) {
            return const SizedBox.shrink();
          }
          final message = globalLoadingMessage.value?.trim() ?? '';
          return Positioned.fill(
            child: PopScope(
              canPop: false,
              child: Stack(
                children: [
                  const ModalBarrier(
                    dismissible: false,
                    color: Colors.transparent,
                  ),
                  if (message.isNotEmpty)
                    Positioned(
                      left: Design.spacing.lg,
                      right: Design.spacing.lg,
                      bottom: Design.spacing.xl,
                      child: IgnorePointer(
                        child: SafeArea(
                          top: false,
                          child: Center(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: Design.spacing.md,
                                vertical: Design.spacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: context.colors.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: context.colors.border,
                                  width: 1,
                                ),
                                boxShadow: context.colors.neumoShadowSoft,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        context.colors.primary,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: Design.spacing.sm),
                                  Flexible(
                                    child: Text(
                                      message,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.typo.labelMedium.copyWith(
                                        color: context.colors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case LoadingType.circular:
        return _buildCircular(context);
      case LoadingType.dots:
        return _AppLoadingDots(size: size, color: color);
      case LoadingType.pulse:
        return _AppLoadingPulse(size: size, color: color);
    }
  }

  static bool get isIOS => GetPlatform.isIOS;

  Widget _buildCircular(BuildContext context) {
    final resolvedColor = color ?? context.colors.primary;
    return SizedBox(
      height: size.value,
      width: size.value,
      child: isIOS
          ? CupertinoActivityIndicator(color: resolvedColor)
          : CircularProgressIndicator(
              strokeWidth: strokeWidth ?? _getStrokeWidth(),
              color: resolvedColor,
            ),
    );
  }

  double _getStrokeWidth() {
    switch (size) {
      case LoadingSize.small:
        return 2.0;
      case LoadingSize.medium:
        return 3.0;
      case LoadingSize.large:
        return 4.0;
      case LoadingSize.xlarge:
        return 5.0;
    }
  }
}

// ===== DOTS ANIMATION (looping) =====
// Used in the AI thinking bubble while waiting for AI response.

class _AppLoadingDots extends StatefulWidget {
  const _AppLoadingDots({this.size = LoadingSize.medium, this.color});
  final LoadingSize size;
  final Color? color;

  @override
  State<_AppLoadingDots> createState() => _AppLoadingDotsState();
}

class _AppLoadingDotsState extends State<_AppLoadingDots>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (i) {
      return AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 600),
      );
    });
    _animations = _controllers.map((c) {
      return Tween<double>(begin: 0.4, end: 1.0).animate(
        CurvedAnimation(parent: c, curve: Curves.easeInOut),
      );
    }).toList();

    // Stagger each dot's loop
    for (int i = 0; i < _controllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 180), () {
        if (mounted) {
          _controllers[i].repeat(reverse: true);
        }
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dotSize = widget.size.value * 0.28;
    final color = widget.color ?? context.colors.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (i) {
        return AnimatedBuilder(
          animation: _animations[i],
          builder: (context, _) {
            return Container(
              margin: EdgeInsets.symmetric(horizontal: dotSize * 0.2),
              width: dotSize,
              height: dotSize * _animations[i].value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.5 + 0.5 * _animations[i].value),
              ),
            );
          },
        );
      }),
    );
  }
}

// ===== PULSE ANIMATION (looping) =====
// Used on the Splash screen.

class _AppLoadingPulse extends StatefulWidget {
  const _AppLoadingPulse({this.size = LoadingSize.medium, this.color});
  final LoadingSize size;
  final Color? color;

  @override
  State<_AppLoadingPulse> createState() => _AppLoadingPulseState();
}

class _AppLoadingPulseState extends State<_AppLoadingPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.colors.primary;
    final s = widget.size.value;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        return Container(
          height: s,
          width: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.1),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3 * _animation.value),
                blurRadius: 24 * _animation.value,
                spreadRadius: 6 * _animation.value,
              ),
            ],
          ),
          child: Center(
            child: Container(
              height: s * 0.5,
              width: s * 0.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.7 + 0.3 * _animation.value),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ===== OVERLAY WIDGET =====

class AppLoadingOverlay extends StatelessWidget {
  const AppLoadingOverlay({
    super.key,
    this.message,
    this.size = LoadingSize.medium,
  });

  final String? message;
  final LoadingSize size;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AppNeumoSurface(
        padding: EdgeInsets.all(Design.spacing.xl),
        radius: Design.spacing.radiusLarge,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLoading(size: size),
            if (message != null) ...[
              SizedBox(height: Design.spacing.lg),
              Text(
                message!,
                style: context.typo.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ===== CONVENIENCE EXTENSIONS =====

extension AppLoadingExtension on BuildContext {
  void showLoading([String? message]) => AppLoading.showOverlay(message);
  void hideLoading() => AppLoading.hideOverlay();
  void showInlineLoading() => AppLoading.showInline();
  void hideInlineLoading() => AppLoading.hideInline();
}
