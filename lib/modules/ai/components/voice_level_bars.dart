// lib/modules/ai/components/voice_level_bars.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Live neumorphic voice level visualization - animated soft pills driven by
/// normalized amplitude in the range 0.0-1.0.
class VoiceLevelBars extends StatelessWidget {
  const VoiceLevelBars({
    super.key,
    required this.level,
    this.barCount = AppConstants.chatVoiceLevelBarCount,
    this.framed = false,
    this.height,
  });

  final double level;
  final int barCount;
  final bool framed;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final clampedLevel = level.clamp(0.0, 1.0);
    final maxHeight = height ?? Design.spacing.xxxl;
    final minHeight = math.max(Design.spacing.xs, maxHeight * 0.22);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 120);

    final bars = SizedBox(
      height: maxHeight,
      width: double.infinity,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(barCount, (index) {
          final phase = (index / math.max(barCount, 1)) * math.pi * 2;
          final wave = (math.sin(phase) + 1) / 2;
          final barLevel =
              (clampedLevel * (0.52 + wave * 0.48)).clamp(0.0, 1.0);
          final barHeight = minHeight + (maxHeight - minHeight) * barLevel;
          final isActive = barLevel > 0.08;

          return Expanded(
            child: Center(
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOutCubic,
                width: 4.5,
                height: barHeight,
                decoration: BoxDecoration(
                  gradient: isActive ? colors.neumoPrimaryGradient() : null,
                  color: isActive ? null : colors.primary.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(999),
                  border: isActive
                      ? null
                      : Border.all(
                          color: colors.border.withValues(alpha: 0.25),
                          width: 0.5,
                        ),
                  boxShadow: isActive ? colors.neumoPrimaryShadowSoft : null,
                ),
              ),
            ),
          );
        }),
      ),
    );

    if (!framed) return bars;

    return AppNeumoSurface(
      depth: ENeumoDepth.inset,
      radius: 999,
      padding: EdgeInsets.symmetric(
        horizontal: Design.spacing.md,
        vertical: Design.spacing.xs + 2,
      ),
      child: bars,
    );
  }
}
