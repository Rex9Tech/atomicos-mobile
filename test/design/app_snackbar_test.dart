import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    AppSnackbar.dismiss();
    Get.reset();
  });

  testWidgets(
    'AppSnackbar supports rapid replacement and dismissal without AnimationController errors',
    (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: Design.theme.light,
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  AppSnackbar.error('First error message');
                  AppSnackbar.error('Second error message');
                },
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Second error message'), findsOneWidget);
      expect(find.text('First error message'), findsNothing);

      // Swipe up to dismiss immediately, then pump past GetX's old 200ms crash window.
      await tester.drag(find.text('Second error message'), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AppSnackbar displays custom title when provided and falls back otherwise',
    (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: Design.theme.light,
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  AppSnackbar.success(
                    'Your AI summary for "Weekly sync" is ready to view.',
                    title: 'Summary ready',
                  );
                },
                child: const Text('Notify'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Notify'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Summary ready'), findsOneWidget);
      expect(
        find.text('Your AI summary for "Weekly sync" is ready to view.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AppSnackbar falls back to generic title when custom title duplicates message',
    (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          theme: Design.theme.light,
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  AppSnackbar.success(
                    'File compression completed.',
                    title: 'File compression completed.',
                  );
                },
                child: const Text('DuplicateTitle'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('DuplicateTitle'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Success'), findsOneWidget);
      expect(find.text('File compression completed.'), findsOneWidget);
    },
  );
}
