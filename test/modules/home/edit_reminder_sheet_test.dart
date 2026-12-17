// test/modules/home/edit_reminder_sheet_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/home/widgets/edit_reminder_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en', 'US');
  });

  tearDown(Get.reset);

  testWidgets('EditReminderSheet shows grey Cancel + Save actions and invokes Save cleanly', (
    tester,
  ) async {
    var savedTitle = '';
    var dismissCalled = 0;

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.dark,
        home: Scaffold(
          body: EditReminderSheet(
            initialTitle: 'Improve Task Extraction',
            initialDueLocal: DateTime(2026, 12, 18, 11, 11),
            onSave: (title, due) async {
              savedTitle = title;
              return true;
            },
            onDismiss: () async {
              dismissCalled++;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppLocales.common.cancel.tr), findsOneWidget);
    expect(find.text(AppLocales.common.save.tr), findsOneWidget);
    expect(find.text(AppLocales.atom.dismissReminder.tr), findsNothing);
    expect(find.byIcon(Design.icons.delete), findsOneWidget);

    await tester.tap(find.text(AppLocales.common.save.tr));
    await tester.pumpAndSettle();
    expect(savedTitle, 'Improve Task Extraction');
    expect(dismissCalled, 0);
  });

  testWidgets('EditReminderSheet header delete icon invokes onDismiss', (
    tester,
  ) async {
    var dismissCalled = 0;

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Scaffold(
          body: EditReminderSheet(
            initialTitle: 'Old Reminder',
            initialDueLocal: DateTime(2026, 12, 18, 9, 0),
            onSave: (_, _) async => true,
            onDismiss: () async {
              dismissCalled++;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Design.icons.delete));
    await tester.pumpAndSettle();
    expect(dismissCalled, 1);
  });
}
