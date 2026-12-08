// lib/modules/auth/pages/auth_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/helpers/helpers.dart';

import '../../setting/setting.dart';
import '../auth.dart';

class AuthPage extends GetView<AuthController> {
  const AuthPage({super.key});

  static bool get isIOS => GetPlatform.isIOS;
  @override
  Widget build(BuildContext context) {
    final settingsController = Get.find<SettingController>();
    Widget buildFlagIcon(BuildContext context, {String? locale}) {
      final String code = locale ?? settingsController.localeCode.value;
      return Text(
        FlagHelper.getEmoji(code),
        style: context.typo.bodyLarge.copyWith(
          fontSize: Design.spacing.iconLarge,
        ),
      );
    }

    return AppPage(
      showTimeZone: false,
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Padding(
              padding: EdgeInsets.only(top: isIOS ? Design.spacing.sm : 0),
              child: Obx(
                () => AppButton(
                  type: EButtonType.icon,
                  icon: settingsController.themeIcon,
                  tooltip: settingsController.themeLabel,
                  onPressed: settingsController.toggleTheme,
                ),
              ),
            ),
            Obx(
              () => PopupMenuButton<String>(
                icon: buildFlagIcon(context),
                onSelected: settingsController.changeLocale,
                itemBuilder: (context) => settingsController.supportedLocales
                    .map(
                      (entry) => PopupMenuItem<String>(
                        value: entry.key,
                        child: Obx(
                          () => Row(
                            children: [
                              buildFlagIcon(context, locale: entry.key),
                              SizedBox(width: Design.spacing.sm),
                              Text(entry.value),
                              if (settingsController.isLocale(entry.key))
                                Icon(
                                  Design.icons.check,
                                  size: Design.spacing.iconSmall,
                                ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ],
      padding: EdgeInsets.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bottomInset =
              Design.spacing.xl + MediaQuery.paddingOf(context).bottom;
          final minHeight =
              (constraints.maxHeight - Design.spacing.lg - bottomInset).clamp(
                0.0,
                double.infinity,
              );
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              Design.spacing.screenPadding,
              Design.spacing.lg,
              Design.spacing.screenPadding,
              bottomInset,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    AppLocales.auth.initial.title.tr,
                    style: context.typo.headline1,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: Design.spacing.md),
                  Text(
                    AppLocales.auth.initial.subtitle.tr,
                    style: context.typo.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: Design.spacing.xxxl),
                  AppButton(
                    isExpanded: true,
                    text: AppLocales.auth.initial.continueWithGoogle.tr,
                    onPressed: controller.signInWithGoogle,
                    type: EButtonType.google,
                  ),
                  SizedBox(height: Design.spacing.xl),
                  Row(
                    children: [
                      Expanded(child: Divider(color: context.colors.divider)),
                      Padding(
                        padding: Design.spacing.paddingSymmetric(
                          h: Design.spacing.lg,
                        ),
                        child: Text(
                          AppLocales.auth.initial.or.tr,
                          style: context.typo.bodyMedium,
                        ),
                      ),
                      Expanded(child: Divider(color: context.colors.divider)),
                    ],
                  ),
                  SizedBox(height: Design.spacing.xl),
                  Obx(
                    () => AppInputField(
                      label: AppLocales.auth.shared.emailLabel.tr,
                      hint: AppLocales.auth.shared.emailHint.tr,
                      helper: AppLocales.auth.initial.emailHelper.tr,
                      error: controller.emailError.value,
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (value) => controller.email.value = value,
                    ),
                  ),
                  SizedBox(height: Design.spacing.xl),
                  AppButton(
                    isExpanded: true,
                    text: AppLocales.auth.shared.continueButton.tr,
                    onPressed: controller.handleContinue,
                    type: EButtonType.primary,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
