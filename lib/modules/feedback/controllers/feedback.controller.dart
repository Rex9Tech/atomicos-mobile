// lib/modules/feedback/controllers/feedback.controller.dart
import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';
import '../../auth/auth.dart';
import '../services/feedback.service.dart';

class FeedbackController extends GetxController {
  late final FeedbackService _service;

  final textController = TextEditingController();
  final rating = 8.obs; // 1 to 10 scale
  final isSubmitting = false.obs;
  final rewardCredits = 0.obs;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<FeedbackService>()) {
      _service = Get.find<FeedbackService>();
    } else {
      _service = Get.put(FeedbackService());
    }
    unawaited(_loadRewardCredits());
  }

  Future<void> _loadRewardCredits() async {
    rewardCredits.value = await _service.fetchFeedbackRewardCredits();
  }

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }

  void setRating(int value) {
    if (value >= 1 && value <= 10) {
      rating.value = value;
    }
  }

  Future<bool> submitFeedback() async {
    final content = textController.text.trim();
    if (content.isEmpty) {
      AppSnackbar.warning(AppLocales.feedback.emptyWarning.tr);
      return false;
    }

    try {
      isSubmitting.value = true;

      final appVersion = AppInfo.version;

      String os = 'unknown';
      if (!kIsWeb) {
        if (Platform.isAndroid) os = 'Android';
        if (Platform.isIOS) os = 'iOS';
      }

      final payload = <String, dynamic>{
        FeedbackKeys.content: content,
        FeedbackKeys.rating: rating.value,
        FeedbackKeys.page: Get.currentRoute,
        FeedbackKeys.os: os,
        FeedbackKeys.appVersion: appVersion,
        FeedbackKeys.metadata: {
          FeedbackKeys.currentRoute: Get.currentRoute,
          FeedbackKeys.timestamp: AppDateTime.toUtcIso(DateTime.now()),
          FeedbackKeys.buildNumber: AppInfo.versionCode,
          FeedbackKeys.fullVersion: AppInfo.fullVersion,
        },
      };

      final response = await _service.submitFeedback(payload);

      if (response.success) {
        if (Get.isRegistered<AuthController>()) {
          unawaited(Get.find<AuthController>().getCurrentUser());
        }
        textController.clear();
        rating.value = 8;
        // Drop the keyboard, then leave the form — without this the IME
        // could float over the next screen.
        FocusManager.instance.primaryFocus?.unfocus();
        if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
          Get.back(); // Close bottom sheet/dialog smoothly
        } else if (Get.key.currentState?.canPop() ?? false) {
          Get.back(); // Leave the feedback screen
        }
        AppSnackbar.success(
          response.message.isNotEmpty
              ? response.message
              : 'Thank you for your feedback!',
        );
        return true;
      } else {
        AppSnackbar.error(
          response.message.isNotEmpty
              ? response.message
              : 'Failed to submit feedback. Please try again.',
        );
        return false;
      }
    } catch (e) {
      AppSnackbar.error(AppLocales.feedback.submitFailed.tr);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }
}
