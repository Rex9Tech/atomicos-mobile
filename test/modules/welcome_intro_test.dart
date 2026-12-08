// test/modules/welcome_intro_test.dart
//
// First-run welcome: three steps, Next pages through them, Skip (or any
// guided action) marks the intro as seen so Home never shows it again.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/welcome/pages/welcome_intro.page.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeStorageService storage;

  setUp(() {
    Get.testMode = true;
    storage = FakeStorageService();
    Get.put<StorageService>(storage);
    Get.addTranslations(AppTranslations().keys);
  });

  tearDown(Get.reset);

  testWidgets('walks the three steps and Skip marks the intro as seen',
      (tester) async {
    Get.updateLocale(const Locale('en', 'US'));

    await tester.pumpWidget(
      GetMaterialApp(home: const WelcomeIntroPage()),
    );
    await tester.pump();

    expect(find.text('Atoms are your captures'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Neurons keep Atoms together'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Ask your AI anything'), findsOneWidget);
    expect(find.text('Record Your First Meeting'), findsOneWidget);
    expect(find.text('Write a Quick Note'), findsOneWidget);

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(storage.getWelcomeIntroSeen(), true);
  });
}
