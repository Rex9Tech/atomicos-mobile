// lib/modules/feedback/pages/feedback.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

import '../controllers/feedback.controller.dart';

/// Full-screen feedback form.
///
/// Was a bottom sheet — its keyboard handling was unreliable (closing the
/// sheet could leave the IME floating over the next screen, and scrolling
/// moved the close button off-screen). As a regular screen, back
/// navigation + [KeyboardDismissObserver] give the keyboard its normal
/// lifecycle.
class FeedbackPage extends GetView<FeedbackController> {
  const FeedbackPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      showBackButton: true,
      showTimeZone: false,
      title: AppLocales.feedback.title.tr,
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: Design.spacing.lg,
          vertical: Design.spacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Free credits reward banner (configured in Core Admin AppSetting)
            Obx(() {
              final credits = controller.rewardCredits.value;
              if (credits <= 0) return const SizedBox.shrink();
              final freeMins = credits * 10;
              final colors = context.colors;

              return Padding(
                padding: EdgeInsets.only(bottom: Design.spacing.lg),
                child: AppNeumoSurface(
                  soft: true,
                  radius: Design.spacing.radiusLarge,
                  padding: EdgeInsets.all(Design.spacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.card_giftcard_rounded,
                          size: 21,
                          color: colors.primary,
                        ),
                      ),
                      SizedBox(width: Design.spacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Earn $credits Free Credits',
                              style: context.typo.labelLarge.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: Design.spacing.xs - 2),
                            Text(
                              'Share your feedback to get $credits credits ($freeMins free mins) — one-time bonus.',
                              style: context.typo.caption.copyWith(
                                color: colors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

            // Rating Slider Bar (1 to 10)
            Obx(
              () => AppRatingSlider(
                value: controller.rating.value.toDouble(),
                onChanged: (val) => controller.setRating(val.round()),
                label: AppLocales.feedback.rateExperience.tr,
              ),
            ),
            SizedBox(height: Design.spacing.lg),

            // Feedback input field
            AppInputField(
              label: AppLocales.feedback.tellUsMore.tr,
              hint: AppLocales.feedback.placeholder.tr,
              controller: controller.textController,
              maxLines: 6,
              minLines: 5,
              onChanged: (_) {},
            ),
            SizedBox(height: Design.spacing.xl),

            // Submit Button
            Obx(
              () => SizedBox(
                width: double.infinity,
                child: controller.isSubmitting.value
                    ? const Center(child: AppLoading())
                    : AppButton(
                        text: AppLocales.feedback.submit.tr,
                        onPressed: () => controller.submitFeedback(),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
