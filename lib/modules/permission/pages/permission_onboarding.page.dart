import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:rexone_mobile/constants/constants.dart';
import 'package:rexone_mobile/design/design.dart';

import '../controllers/permission_onboarding.controller.dart';

class PermissionOnboardingPage extends GetView<PermissionOnboardingController> {
  const PermissionOnboardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppPage(
      backgroundColor: colors.background,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.md,
              Design.spacing.screenPadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(context),
                SizedBox(height: Design.spacing.lg),
                Text(
                  AppLocales.permission.title.tr,
                  style: context.typo.headline3.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                SizedBox(height: Design.spacing.xs),
                Text(
                  AppLocales.permission.subtitle.tr,
                  style: context.typo.bodyMedium.copyWith(
                    color: colors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: Design.spacing.md),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Design.spacing.screenPadding,
                    vertical: Design.spacing.sm,
                  ),
                  child: const AppSkeletonList(itemCount: 3, itemHeight: 96),
                );
              }
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  Design.spacing.screenPadding,
                  Design.spacing.sm,
                  Design.spacing.screenPadding,
                  Design.spacing.lg,
                ),
                children: [
                  _PermissionRow(
                    icon: Design.icons.micOutline,
                    title: AppLocales.ai.micPermissionTitle.tr,
                    message: AppLocales.ai.micPermissionMessage.tr,
                    granted: controller.micGranted.value,
                    onRequest: controller.requestMic,
                  ),
                  SizedBox(height: Design.spacing.md),
                  _PermissionRow(
                    icon: Design.icons.camera,
                    title: AppLocales.user.cameraPermissionTitle.tr,
                    message: AppLocales.user.cameraPermissionMessage.tr,
                    granted: controller.cameraGranted.value,
                    onRequest: controller.requestCamera,
                  ),
                  SizedBox(height: Design.spacing.md),
                  _PermissionRow(
                    icon: Design.icons.gallery,
                    title: AppLocales.user.photosPermissionTitle.tr,
                    message: AppLocales.user.photosPermissionMessage.tr,
                    granted: controller.photosGranted.value,
                    onRequest: controller.requestPhotos,
                  ),
                ],
              );
            }),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.sm,
              Design.spacing.screenPadding,
              Design.spacing.lg,
            ),
            child: _buildActions(context),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        AppNeumoPressable(
          onTap: Get.back,
          circle: true,
          soft: true,
          width: 44,
          height: 44,
          padding: EdgeInsets.zero,
          child: Icon(
            Design.icons.backArrow,
            size: Design.spacing.iconSmall,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final colors = context.colors;

    return Obx(
      () => Row(
        children: [
          if (!controller.allGranted) ...[
            Expanded(
              child: AppButton(
                text: AppLocales.permission.grantAll.tr,
                isExpanded: true,
                onPressed: controller.isLoading.value
                    ? null
                    : controller.requestAll,
              ),
            ),
            SizedBox(width: Design.spacing.md),
          ],
          Expanded(
            child: AppNeumoPressable(
              onTap: Get.back,
              radius: 999,
              padding: EdgeInsets.symmetric(vertical: Design.spacing.md),
              child: Center(
                child: Text(
                  AppLocales.permission.done.tr,
                  style: context.typo.labelLarge.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.message,
    required this.granted,
    required this.onRequest,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool granted;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppNeumoPressable(
      onTap: granted ? null : onRequest,
      radius: Design.spacing.radiusXLarge,
      padding: EdgeInsets.all(Design.spacing.lg),
      child: Row(
        children: [
          AppNeumoSurface(
            circle: true,
            soft: true,
            width: 48,
            height: 48,
            padding: EdgeInsets.zero,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primary.withValues(alpha: 0.12),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: colors.primary,
                ),
              ),
            ),
          ),
          SizedBox(width: Design.spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.typo.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                SizedBox(height: Design.spacing.xs / 2),
                Text(
                  message,
                  style: context.typo.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: Design.spacing.sm),
          AppNeumoSurface(
            circle: true,
            soft: true,
            depth: granted ? ENeumoDepth.inset : ENeumoDepth.raised,
            width: 34,
            height: 34,
            padding: EdgeInsets.zero,
            child: Center(
              child: Icon(
                granted ? Design.icons.check : Design.icons.rightArrow,
                size: Design.spacing.iconSmall,
                color: granted ? colors.primary : colors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
