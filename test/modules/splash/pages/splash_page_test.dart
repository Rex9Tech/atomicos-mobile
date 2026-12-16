import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/auth/auth.dart';
import 'package:atomicos_mobile/modules/splash/splash.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.put<VersionService>(FakeVersionService());
    Get.put<StorageService>(FakeStorageService());
    Get.put<AuthService>(FakeAuthService());
    Get.put<AnalyticsService>(FakeAnalyticsService());
    Get.put<SocketService>(FakeSocketService());
    Get.put<PushNotificationService>(FakePushNotificationService());
    Get.put<MediaDownloadService>(FakeMediaDownloadService());
    Get.put(AuthController());
    Get.put(SplashController());
  });

  tearDown(Get.reset);

  testWidgets('renders mascot and loader immediately, then reveals VPN hint after 3 seconds', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.dark,
        home: const SplashPage(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text(AppConfig.appName), findsOneWidget);
    expect(find.text(AppLocales.common.startingUp.tr), findsOneWidget);
    expect(find.text(AppLocales.common.vpnHint.tr), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    expect(find.text(AppLocales.common.vpnHint.tr), findsNothing);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppLocales.common.vpnHint.tr), findsOneWidget);
  });

  testWidgets('disposing before 3 seconds cancels VPN hint timer cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.dark,
        home: const SplashPage(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
