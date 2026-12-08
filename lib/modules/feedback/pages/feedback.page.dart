// lib/modules/feedback/pages/feedback.page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

import '../controllers/feedback.controller.dart';

/// Full-screen feedback form.
///
/// Was a bottom sheet - its keyboard handling was unreliable (closing the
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
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Design.spacing.screenPadding,
          Design.spacing.md,
          Design.spacing.screenPadding,
          Design.spacing.xl + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppLocales.feedback.description.tr,
              style: context.typo.bodyMedium.copyWith(
                color: context.colors.textSecondary,
                height: 1.45,
              ),
            ),
            SizedBox(height: Design.spacing.lg),

            // Rating Slider Bar (1 to 10)
            Obx(
              () => AppRatingSlider(
                value: controller.rating.value.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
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
              () => controller.isSubmitting.value
                  ? const Center(child: AppLoading())
                  : AppButton(
                      isExpanded: true,
                      text: AppLocales.feedback.submit.tr,
                      onPressed: () => controller.submitFeedback(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
