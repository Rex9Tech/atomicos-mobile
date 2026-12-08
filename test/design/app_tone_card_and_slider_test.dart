import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Get.reset);

  testWidgets('AppToneCard stays intrinsic height inside Expanded without stretching full viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: AppToneCard(
                    title: 'Could not load recap right now',
                    tone: EAppToneCardTone.error,
                    leadingIcon: Design.icons.warning,
                    footer: AppButton(
                      text: 'Retry',
                      isExpanded: true,
                      onPressed: () {},
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cardBox = tester.getSize(find.byType(AppToneCard));
    final scaffoldBox = tester.getSize(find.byType(Scaffold));
    expect(cardBox.height, lessThan(scaffoldBox.height * 0.5));
  });

  testWidgets('AppRatingSlider renders a visible track with non-zero size', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AppRatingSlider(
              value: 8,
              min: 1,
              max: 10,
              divisions: 9,
              onChanged: (_) {},
              label: 'Rate experience',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sliderSize = tester.getSize(find.byType(AppRatingSlider));
    expect(sliderSize.width, greaterThan(200));
    expect(sliderSize.height, greaterThan(48));
  });
}
