// lib/design/components/app_rating_slider.dart
import 'package:flutter/material.dart';
import 'package:atomicos_mobile/design/design.dart';

class AppRatingSlider extends StatelessWidget {
  const AppRatingSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1.0,
    this.max = 10.0,
    this.divisions = 9,
    this.label,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final double min;
  final double max;
  final int divisions;
  final String? label;

  static (String emoji, String text) getSentiment(int rating, {int max = 10}) {
    final ratio = max > 0 ? rating / max : 0.0;
    if (ratio <= 0.2) return ('😞', 'Needs Work');
    if (ratio <= 0.4) return ('😕', 'Could Be Better');
    if (ratio <= 0.6) return ('😐', 'Neutral');
    if (ratio <= 0.8) return ('🙂', 'Good');
    return ('🤩', 'Exceptional!');
  }

  @override
  Widget build(BuildContext context) {
    final intRating = value.round();
    final (emoji, sentimentText) = getSentiment(intRating, max: max.round());
    final span = max - min;
    final fraction = span > 0 ? ((value - min) / span).clamp(0.0, 1.0) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (label != null)
              Flexible(
                child: Text(
                  label!,
                  overflow: TextOverflow.ellipsis,
                  style: context.typo.caption.copyWith(
                    color: context.colors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            SizedBox(width: Design.spacing.sm),
            AppNeumoSurface(
              depth: ENeumoDepth.raised,
              soft: true,
              color: context.colors.neumoTinted,
              radius: Design.spacing.radiusLarge,
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.sm + Design.spacing.xs,
                vertical: Design.spacing.xs + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    emoji,
                    style: const TextStyle(fontSize: AppFontSizes.bodyMedium),
                  ),
                  SizedBox(width: Design.spacing.xs),
                  Text(
                    '$intRating / ${max.toInt()}',
                    style: context.typo.caption.copyWith(
                      color: context.colors.primary,
                      fontWeight: AppFontWeights.bold,
                    ),
                  ),
                  SizedBox(width: Design.spacing.xs),
                  Text(
                    '($sentimentText)',
                    style: context.typo.caption.copyWith(
                      color: context.colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: Design.spacing.xs),
        SizedBox(
          height: Design.spacing.lg + Design.spacing.xs,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: Design.spacing.sm),
                child: AppNeumoSurface(
                  depth: ENeumoDepth.inset,
                  soft: true,
                  height: Design.spacing.sm + 2,
                  width: double.infinity,
                  radius: Design.spacing.radiusLarge,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: fraction,
                      heightFactor: 1.0,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: context.colors.neumoPrimaryGradient(),
                          borderRadius: BorderRadius.circular(
                            Design.spacing.radiusLarge,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Colors.transparent,
                  inactiveTrackColor: Colors.transparent,
                  activeTickMarkColor: Colors.transparent,
                  inactiveTickMarkColor: Colors.transparent,
                  overlayColor: context.colors.primary.withValues(alpha: 0.16),
                  trackHeight: Design.spacing.sm + 2,
                  trackShape: const RectangularSliderTrackShape(),
                  thumbShape: _NeumoSliderThumbShape(
                    radius: Design.spacing.sm + 3,
                    gradient: context.colors.neumoPrimaryGradient(),
                    shadows: context.colors.neumoPrimaryShadowSoft,
                    rimColor: context.colors.onPrimary.withValues(alpha: 0.45),
                  ),
                ),
                child: Slider(
                  value: value,
                  min: min,
                  max: max,
                  divisions: divisions,
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: Design.spacing.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${min.toInt()} (Low)',
                style: context.typo.caption.copyWith(
                  color: context.colors.textSecondary.withValues(alpha: 0.6),
                  fontSize: AppFontSizes.labelSmall,
                ),
              ),
              Text(
                '${((min + max) / 2).toInt()}',
                style: context.typo.caption.copyWith(
                  color: context.colors.textSecondary.withValues(alpha: 0.6),
                  fontSize: AppFontSizes.labelSmall,
                ),
              ),
              Text(
                '${max.toInt()} (High)',
                style: context.typo.caption.copyWith(
                  color: context.colors.textSecondary.withValues(alpha: 0.6),
                  fontSize: AppFontSizes.labelSmall,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NeumoSliderThumbShape extends SliderComponentShape {
  const _NeumoSliderThumbShape({
    required this.radius,
    required this.gradient,
    required this.shadows,
    required this.rimColor,
  });

  final double radius;
  final Gradient gradient;
  final List<BoxShadow> shadows;
  final Color rimColor;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;

    for (final shadow in shadows) {
      final paint = Paint()
        ..color = shadow.color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow.blurRadius * 0.6);
      canvas.drawCircle(center + shadow.offset, radius + shadow.spreadRadius, paint);
    }

    final rect = Rect.fromCircle(center: center, radius: radius);
    final fillPaint = Paint()..shader = gradient.createShader(rect);
    canvas.drawCircle(center, radius, fillPaint);

    final rimPaint = Paint()
      ..color = rimColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    canvas.drawCircle(center, radius - 0.9, rimPaint);
  }
}
