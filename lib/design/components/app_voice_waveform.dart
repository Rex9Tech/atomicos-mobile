// lib/design/components/app_voice_waveform.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:atomicos_mobile/design/design.dart';

/// Single-source neumorphic voice & audio frequency waveform component used
/// across the inline Ask composer, voice command sheet, AI page, and live
/// meeting recorder.
class AppVoiceWaveform extends StatefulWidget {
  const AppVoiceWaveform({
    super.key,
    this.level,
    this.active = true,
    this.barCount = 16,
    this.height = 26,
    this.barWidth = 3.5,
    this.framed = false,
  });

  /// Optional normalized microphone input level (`0.0..1.0`). When `null`,
  /// [active] drives a live balanced frequency animation.
  final double? level;
  final bool active;
  final int barCount;
  final double height;
  final double barWidth;

  /// Wraps the waveform inside a soft inset neumorphic pill container.
  final bool framed;

  @override
  State<AppVoiceWaveform> createState() => _AppVoiceWaveformState();
}

class _AppVoiceWaveformState extends State<AppVoiceWaveform>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant AppVoiceWaveform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active ||
        (oldWidget.level == null) != (widget.level == null)) {
      _syncTicker();
    }
  }

  void _syncTicker() {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final needsContinuousWave =
        widget.active && widget.level == null && !reduceMotion;
    if (needsContinuousWave) {
      if (!_wave.isAnimating) _wave.repeat();
    } else if (_wave.isAnimating) {
      _wave.stop();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  double _barHeight(int index, double phase) {
    final maxH = widget.height;
    final minH = math.min(maxH, 4.0);
    final denominator = widget.barCount > 1 ? widget.barCount - 1 : 1;
    final norm = index / denominator;
    final centerEnvelope = (1.0 - (norm - 0.5).abs() * 1.25).clamp(0.28, 1.0);

    if (!widget.active) {
      return (minH + (maxH - minH) * 0.16 * centerEnvelope).clamp(minH, maxH);
    }

    final level = widget.level;
    if (level != null) {
      final amp = level.clamp(0.08, 1.0);
      final spread = 0.82 + 0.18 * math.sin(index * 1.15);
      final modulated = amp * (0.42 + 0.58 * centerEnvelope) * spread;
      return (minH + (maxH - minH) * modulated.clamp(0.08, 1.0)).clamp(minH, maxH);
    }

    final osc = 0.5 + 0.5 * math.sin(phase + index * 0.72);
    final liveRatio = centerEnvelope * (0.28 + 0.72 * osc);
    return (minH + (maxH - minH) * liveRatio).clamp(minH, maxH);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final animDuration = widget.level != null && !reduceMotion
        ? const Duration(milliseconds: 90)
        : Duration.zero;
    final bars = SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _wave,
        builder: (context, _) {
          final phase = _wave.value * 2 * math.pi;
          final gradient = widget.active
              ? LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    colors.primary,
                    Design.colors.primaryLight,
                  ],
                )
              : null;

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(widget.barCount, (index) {
              return AnimatedContainer(
                duration: animDuration,
                curve: Curves.easeOutCubic,
                width: widget.barWidth,
                height: _barHeight(index, phase),
                decoration: BoxDecoration(
                  gradient: gradient,
                  color: widget.active
                      ? null
                      : colors.primary.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(999),
                ),
              );
            }),
          );
        },
      ),
    );

    if (!widget.framed) return bars;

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
