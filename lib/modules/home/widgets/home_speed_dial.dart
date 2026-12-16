// lib/modules/home/widgets/home_speed_dial.dart
//
// Expandable floating action button (speed dial) for the Home screen.
// Consolidates New Atom, Ask Atom, and Search into a single floating button
// that expands smoothly into 3 labeled actions on tap.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';

class HomeSpeedDial extends StatefulWidget {
  const HomeSpeedDial({
    super.key,
    required this.onNewAtom,
    required this.onAskAtom,
    required this.onSearch,
    this.onVoiceCommand,
  });

  final VoidCallback onNewAtom;
  final VoidCallback onAskAtom;
  final VoidCallback onSearch;
  final VoidCallback? onVoiceCommand;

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
        // Dimmed backdrop scrim - tapping anywhere outside collapses the dial.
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
                      if (widget.onVoiceCommand != null) ...[
                        _SpeedDialActionItem(
                          animation: _expandAnimation,
                          intervalStart: 0.24,
                          icon: Design.icons.mic,
                          label: AppLocales.home.voiceCommand.tr,
                          badgeLabel: AppLocales.home.holdBrainHint.tr,
                          onTap: () => _trigger(widget.onVoiceCommand!),
                        ),
                        const SizedBox(height: 12),
                      ],
                      _SpeedDialActionItem(
                        animation: _expandAnimation,
                        intervalStart: 0.16,
                        icon: Design.icons.search,
                        label: AppLocales.search.actionLabel.tr,
                        onTap: () => _trigger(widget.onSearch),
                      ),
                      const SizedBox(height: 12),
                      _SpeedDialActionItem(
                        animation: _expandAnimation,
                        intervalStart: 0.08,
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

                // Primary floating toggle button (neumorphic clay)
                Semantics(
                  button: true,
                  label: _isOpen ? 'Close quick actions' : 'Open quick actions',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _toggle,
                      onLongPress: widget.onVoiceCommand != null
                          ? () {
                              HapticFeedback.mediumImpact();
                              _close();
                              widget.onVoiceCommand!();
                            }
                          : null,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AppNeumoSurface(
                            circle: true,
                            width: 50,
                            height: 50,
                            padding: EdgeInsets.zero,
                            depth: _isOpen
                                ? ENeumoDepth.inset
                                : ENeumoDepth.raised,
                            color: _isOpen ? colors.neumo : null,
                            gradient: _isOpen
                                ? null
                                : colors.neumoPrimaryGradient(),
                            shadows: _isOpen
                                ? colors.neumoInsetShadow
                                : colors.neumoPrimaryShadowSoft,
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
                                        size: 22,
                                        color: colors.textPrimary,
                                      )
                                    : Image.asset(
                                        'assets/icons/ai_brain.png',
                                        key: const ValueKey('closed'),
                                        width: 24,
                                        height: 24,
                                        color: colors.onPrimary,
                                        filterQuality: FilterQuality.high,
                                      ),
                              ),
                            ),
                          ),
                          if (widget.onVoiceCommand != null && !_isOpen)
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: IgnorePointer(
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: colors.neumo,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: colors.primary.withValues(
                                        alpha: 0.55,
                                      ),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Icon(
                                    Design.icons.mic,
                                    size: 10,
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                            ),
                        ],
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
    this.badgeLabel,
    this.highlighted = false,
  });

  final Animation<double> animation;
  final double intervalStart;
  final IconData icon;
  final String label;
  final String? badgeLabel;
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
      child: AppNeumoSurface(
        radius: 999,
        soft: true,
        color: colors.neumo,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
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
              if (badgeLabel != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colors.neumoTinted,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeLabel!,
                    style: context.typo.caption.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 10),
              AppNeumoSurface(
                circle: true,
                soft: true,
                width: 36,
                height: 36,
                padding: EdgeInsets.zero,
                depth: highlighted ? ENeumoDepth.raised : ENeumoDepth.inset,
                gradient: highlighted ? colors.neumoPrimaryGradient() : null,
                shadows: highlighted ? colors.neumoPrimaryShadowSoft : null,
                child: Center(
                  child: Icon(
                    icon,
                    size: 18,
                    color: highlighted ? colors.onPrimary : colors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
