// test/design/components/app_date_picker_sheet_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en', 'US');
  });

  tearDown(Get.reset);

  testWidgets('showAppDatePicker selects date and respects Cancel and Done in light & dark themes', (
    tester,
  ) async {
    DateTime? pickedResult = DateTime(1999);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  pickedResult = await showAppDatePicker(
                    context,
                    initialDate: DateTime(2026, 12, 17),
                    firstDate: DateTime(2020, 1, 1),
                    lastDate: DateTime(2030, 12, 31),
                  );
                },
                child: const Text('Open Picker'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open -> select 20th -> Done
    await tester.tap(find.text('Open Picker'));
    await tester.pumpAndSettle();

    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Dec 17, 2026'), findsOneWidget);

    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 20, 2026'), findsOneWidget);

    await tester.tap(find.text(AppLocales.permission.done.tr));
    await tester.pumpAndSettle();
    expect(pickedResult, DateTime(2026, 12, 20));

    // Open in dark theme -> step back month -> Cancel returns null
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.dark,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  pickedResult = await showAppDatePicker(
                    context,
                    initialDate: DateTime(2026, 12, 17),
                    firstDate: DateTime(2020, 1, 1),
                    lastDate: DateTime(2030, 12, 31),
                  );
                },
                child: const Text('Open Dark'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Design.icons.leftArrow));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);

    await tester.tap(find.text(AppLocales.common.cancel.tr));
    await tester.pumpAndSettle();
    expect(pickedResult, isNull);
  });
}
