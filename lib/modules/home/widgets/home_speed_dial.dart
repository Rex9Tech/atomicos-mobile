// lib/modules/home/widgets/home_speed_dial.dart
//
// Expandable floating action button (speed dial) for the Home screen.
// Consolidates New Atom, Ask Atom, and Search into a single floating button
// that expands smoothly into 3 labeled actions on tap.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/design/design.dart';
import 'package:rexone_mobile/locales/locales.dart';

class HomeSpeedDial extends StatefulWidget {
  const HomeSpeedDial({
    super.key,
    required this.onNewAtom,
    required this.onAskAtom,
    required this.onSearch,
  });

  final VoidCallback onNewAtom;
  final VoidCallback onAskAtom;
  final VoidCallback onSearch;

  @override
  State<HomeSpeedDial> createState() => _HomeSpeedDialState();
}

class _HomeSpeedDialState extends State<HomeSpeedDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _expandAnimation;
  bool _isOpen = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _expandAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    HapticFeedback.lightImpact();
    setState(() {
      _isOpen = !_isOpen;
      if (_isOpen) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    });
  }

  void _close() {
    if (!_isOpen) return;
    setState(() {
      _isOpen = false;
      _controller.reverse();
    });
  }

  void _trigger(VoidCallback action) {
    HapticFeedback.selectionClick();
    _close();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        // Dimmed backdrop scrim — tapping anywhere outside collapses the dial.
        IgnorePointer(
          ignoring: !_isOpen,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: AnimatedOpacity(
              opacity: _isOpen ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 200),
              child: Container(
                color: Colors.black.withValues(alpha: 0.42),
              ),
            ),
          ),
        ),

        // Bottom-right speed-dial stack.
        Positioned(
          right: Design.spacing.screenPadding,
          bottom: Design.spacing.md,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // 3 expanded action buttons (staggered fade + slide + scale)
                IgnorePointer(
                  ignoring: !_isOpen,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _SpeedDialActionItem(
                        animation: _expandAnimation,
                        intervalStart: 0.20,
                        icon: Design.icons.search,
                        label: AppLocales.search.placeholder.tr.replaceAll(
                          RegExp(r'\.\.\.$'),
                          '',
                        ),
                        onTap: () => _trigger(widget.onSearch),
                      ),
                      const SizedBox(height: 12),
                      _SpeedDialActionItem(
                        animation: _expandAnimation,
                        intervalStart: 0.10,
                        icon: Design.icons.sparkles,
                        label: AppLocales.home.askAtom.tr,
                        onTap: () => _trigger(widget.onAskAtom),
                      ),
                      const SizedBox(height: 12),
                      _SpeedDialActionItem(
                        animation: _expandAnimation,
                        intervalStart: 0.0,
                        icon: Design.icons.atomAdd,
                        label: AppLocales.home.newAtom.tr,
                        highlighted: true,
                        onTap: () => _trigger(widget.onNewAtom),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ),
                ),

                // Primary floating toggle button
                Semantics(
                  button: true,
                  label: _isOpen ? 'Close quick actions' : 'Open quick actions',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _toggle,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          gradient: _isOpen
                              ? null
                              : LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color.lerp(
                                          colors.primary,
                                          Colors.white,
                                          0.16,
                                        ) ??
                                        colors.primary,
                                    colors.primary,
                                    Color.lerp(
                                          colors.primary,
                                          Colors.black,
                                          0.14,
                                        ) ??
                                        colors.primary,
                                  ],
                                ),
                          color: _isOpen ? colors.surface : null,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _isOpen
                                ? colors.border.withValues(alpha: 0.8)
                                : Colors.white.withValues(alpha: 0.24),
                            width: 1,
                          ),
                          boxShadow: [
                            ...colors.neumoShadowSoft,
                            BoxShadow(
                              color: (_isOpen ? Colors.black : colors.primary)
                                  .withValues(alpha: _isOpen ? 0.25 : 0.34),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(
                              scale: animation,
                              child: FadeTransition(
                                opacity: animation,
                                child: child,
                              ),
                            ),
                            child: _isOpen
                                ? Icon(
                                    Design.icons.close,
                                    key: const ValueKey('open'),
                                    size: 26,
                                    color: colors.textPrimary,
                                  )
                                : Image.asset(
                                    'assets/icons/ai_brain.png',
                                    key: const ValueKey('closed'),
                                    width: 30,
                                    height: 30,
                                    color: colors.onPrimary,
                                    filterQuality: FilterQuality.high,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SpeedDialActionItem extends StatelessWidget {
  const _SpeedDialActionItem({
    required this.animation,
    required this.intervalStart,
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final Animation<double> animation;
  final double intervalStart;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final itemAnimation = CurvedAnimation(
      parent: animation,
      curve: Interval(intervalStart, 1.0, curve: Curves.easeOutCubic),
    );

    return AnimatedBuilder(
      animation: itemAnimation,
      builder: (context, child) {
        final t = itemAnimation.value;
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 18),
            child: Transform.scale(
              scale: 0.86 + (0.14 * t),
              alignment: Alignment.centerRight,
              child: child,
            ),
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: highlighted
                    ? colors.primary.withValues(alpha: 0.55)
                    : colors.border.withValues(alpha: 0.75),
                width: highlighted ? 1.2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: context.typo.labelMedium.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: highlighted
                        ? colors.primary
                        : colors.primary.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: highlighted ? colors.onPrimary : colors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
