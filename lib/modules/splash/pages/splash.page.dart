import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

import '../controllers/splash.controller.dart';

class SplashPage extends GetView<SplashController> {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isBlocked = controller.isForceUpdateBlocked.value;
      final version = controller.latestVersion.value;
      final title = (version?.title?.trim().isNotEmpty == true)
          ? version!.title!.trim()
          : AppLocales.update.title.tr;
      final message = (version?.description?.trim().isNotEmpty == true)
          ? version!.description!.trim()
          : AppLocales.update.message.tr;
      final nextNumber = version?.number.trim() ?? '';
      final versionText = nextNumber.isNotEmpty
          ? '${AppInfo.version} (${AppInfo.buildNumber}) -> $nextNumber'
          : '${AppInfo.version} (${AppInfo.buildNumber})';

      return AppPage(
        allowBack: !isBlocked,
        backgroundColor: context.colors.background,
        padding: EdgeInsets.zero,
        child: isBlocked
            ? SafeArea(
                top: false,
                child: Center(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.all(Design.spacing.screenPadding),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppNeumoSurface(
                          circle: true,
                          soft: true,
                          width: 72,
                          height: 72,
                          padding: EdgeInsets.zero,
                          color: Color.alphaBlend(
                            context.colors.warning.withValues(alpha: 0.14),
                            context.colors.neumo,
                          ),
                          child: Center(
                            child: Icon(
                              Design.icons.warning,
                              size: Design.spacing.iconXLarge,
                              color: context.colors.warning,
                            ),
                          ),
                        ),
                        SizedBox(height: Design.spacing.xl),
                        Text(
                          title,
                          style: context.typo.headline3,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: Design.spacing.md),
                        Text(
                          message,
                          style: context.typo.bodyMedium.copyWith(
                            color: context.colors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: Design.spacing.sm),
                        Text(
                          versionText,
                          style: context.typo.caption.copyWith(
                            color: context.colors.textTertiary,
                          ),
                        ),
                        SizedBox(height: Design.spacing.xxl),
                        AppButton(
                          text: AppLocales.update.update.tr,
                          onPressed: controller.openStore,
                          isExpanded: true,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : const Center(
                child: AppLoading(
                  type: LoadingType.pulse,
                  size: LoadingSize.xlarge,
                ),
              ),
      );
    });
  }
}
