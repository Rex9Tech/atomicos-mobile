// lib/modules/auth/pages/signup_info_page.dart
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/routes/routes.dart';

import '../auth.dart';

class SignUpInfoPage extends StatefulWidget {
  const SignUpInfoPage({super.key});

  @override
  State<SignUpInfoPage> createState() => _SignUpInfoPageState();
}

class _SignUpInfoPageState extends State<SignUpInfoPage> {
  late final AuthController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<AuthController>();
    final rawArgs = Get.arguments;
    final arguments = rawArgs is Map
        ? Map<String, dynamic>.from(rawArgs)
        : const <String, dynamic>{};

    if (arguments['email'] != null) {
      controller.email.value = arguments['email'].toString();
    }
    if (arguments['password'] != null) {
      controller.password.value = arguments['password'].toString();
    }
    if (arguments['confirm_password'] != null ||
        arguments['password'] != null) {
      controller.confirmPassword.value =
          (arguments['confirm_password'] ?? arguments['password']).toString();
    }
  }

  @override
  Widget build(BuildContext context) {

    return AppPage(
      showTimeZone: false,
      title: AppLocales.auth.signUpInfo.title.tr,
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
                AppLocales.auth.signUpInfo.heading.tr,
                style: context.typo.headline1,
                textAlign: TextAlign.center,
              ),
              SizedBox(height: Design.spacing.xxxl),

              AppInputField(
                label: AppLocales.auth.signUpInfo.fullNameLabel.tr,
                hint: AppLocales.auth.signUpInfo.fullNameHint.tr,
                onChanged: (value) => controller.fullName.value = value,
              ),
              SizedBox(height: Design.spacing.lg),

              AppInputField(
                label: AppLocales.auth.signUpInfo.usernameLabel.tr,
                hint: AppLocales.auth.signUpInfo.usernameHint.tr,
                onChanged: (value) =>
                    controller.username.value = value.toLowerCase().trim(),
              ),

              SizedBox(height: Design.spacing.xxxl),
              AppButton(
                isExpanded: true,
                text: AppLocales.auth.signUpInfo.createAccountButton.tr,
                onPressed: () => controller.signUp(),
              ),

              SizedBox(height: Design.spacing.lg),
              AppButton(
                type: EButtonType.text,
                onPressed: () {
                  controller.email.value = '';
                  controller.password.value = '';
                  controller.confirmPassword.value = '';
                  controller.signupPin.clear();
                  controller.signupConfirmPin.clear();
                  Get.offAllNamed(AppRoutes.auth);
                },
                text: AppLocales.auth.shared.useDifferentEmail.tr,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
