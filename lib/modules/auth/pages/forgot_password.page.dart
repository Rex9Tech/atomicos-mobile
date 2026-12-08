// lib/modules/auth/pages/forgot_password_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';

import '../auth.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  AuthController get controller => Get.find<AuthController>();
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: controller.email.value);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      showTimeZone: false,
      title: AppLocales.auth.forgotPasscode.title.tr,
      showBackButton: true,
      padding: EdgeInsets.zero,
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            Design.spacing.screenPadding,
            Design.spacing.xl,
            Design.spacing.screenPadding,
            Design.spacing.xl + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                AppLocales.auth.forgotPasscode.subtitle.tr,
                style: context.typo.bodyMedium,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: Design.spacing.xxxl),

              Obx(
                () => AppInputField(
                  label: AppLocales.auth.shared.emailLabel.tr,
                  hint: AppLocales.auth.shared.emailHint.tr,
                  error: controller.emailError.value,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (value) => controller.email.value = value,
                ),
              ),

              SizedBox(height: Design.spacing.xxxl),
              Obx(() {
                final waiting = controller.resendSecondsLeft.value > 0;
                return AppButton(
                  isExpanded: true,
                  text: waiting
                      ? AppLocales.auth.confirmEmail.resendCodeIn.trParams({
                          'seconds': '${controller.resendSecondsLeft.value}',
                        })
                      : AppLocales.auth.forgotPasscode.sendResetLink.tr,
                  onPressed: waiting ? null : controller.forgotPassword,
                );
              }),

              SizedBox(height: Design.spacing.lg),
              AppButton(
                type: EButtonType.text,
                onPressed: () => Get.back(),
                text: AppLocales.auth.forgotPasscode.backToSignIn.tr,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
