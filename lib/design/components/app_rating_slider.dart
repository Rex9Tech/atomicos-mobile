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
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: Design.spacing.sm,
                vertical: Design.spacing.xs,
              ),
              decoration: BoxDecoration(
                color: context.colors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(
                  Design.spacing.radiusMedium,
                ),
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
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: context.colors.primary,
            inactiveTrackColor: context.colors.primary.withValues(alpha: 0.2),
            thumbColor: context.colors.primary,
            overlayColor: context.colors.primary.withValues(alpha: 0.2),
            activeTickMarkColor: Colors.transparent,
            inactiveTickMarkColor: Colors.transparent,
            trackHeight: Design.spacing.xs,
            thumbShape: RoundSliderThumbShape(
              enabledThumbRadius: Design.spacing.sm,
              elevation: Design.spacing.xs,
            ),
          ),
          child: Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            activeColor: context.colors.primary,
            inactiveColor: context.colors.primary.withValues(alpha: 0.2),
            thumbColor: context.colors.primary,
            onChanged: onChanged,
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
