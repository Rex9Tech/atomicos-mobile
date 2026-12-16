// test/routes/app_routes_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';
import '../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeStorageService fakeStorage;

  setUp(() {
    Get.testMode = true;
    fakeStorage = FakeStorageService();
    Get.put<StorageService>(fakeStorage);
  });

  tearDown(() {
    Get.reset();
  });

  group('AppRoutes.navigateContinueURL', () {
    test('falls back to home when continue route is empty or null', () {
      AppRoutes.navigateContinueURL(fakeStorage);

      expect(fakeStorage.getRouteStack(), equals([AppRoutes.home]));
      expect(fakeStorage.getContinueRoute(), isNull);
    });

    test('falls back to home when continue route is auth route', () {
      fakeStorage.setContinueRoute(AppRoutes.auth);

      AppRoutes.navigateContinueURL(fakeStorage);

      expect(fakeStorage.getRouteStack(), equals([AppRoutes.home]));
      expect(fakeStorage.getContinueRoute(), isNull);
    });

    test('falls back to home when continue route is home itself', () {
      fakeStorage.setContinueRoute(AppRoutes.home);

      AppRoutes.navigateContinueURL(fakeStorage);

      expect(fakeStorage.getRouteStack(), equals([AppRoutes.home]));
      expect(fakeStorage.getContinueRoute(), isNull);
    });

    test('preserves home as stack base and consumes valid continue route', () {
      fakeStorage.setContinueRoute(AppRoutes.ai);

      AppRoutes.navigateContinueURL(fakeStorage);

      expect(
        fakeStorage.getRouteStack(),
        equals([AppRoutes.home, AppRoutes.ai]),
      );
      expect(fakeStorage.getContinueRoute(), isNull);
    });
  });

  group('AppRoutes.resolveNotificationRoute (Deep Linking)', () {
    test('resolves relative routes correctly', () {
      expect(AppRoutes.resolveNotificationRoute('/ai'), equals(AppRoutes.ai));
      expect(
        AppRoutes.resolveNotificationRoute('/payment'),
        equals(AppRoutes.payment),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/profile'),
        equals(AppRoutes.profile),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/notifications'),
        equals(AppRoutes.notifications),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/atoms/atom-uuid-123'),
        equals('${AppRoutes.atomDetail}?atom_id=atom-uuid-123'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/contacts/contact-42'),
        equals('${AppRoutes.agenda}?tab=people&contact_id=contact-42'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/spaces/Space-Abc-1'),
        equals('${AppRoutes.molecule}?molecule_id=Space-Abc-1'),
      );
    });

    test('resolves custom app scheme correctly', () {
      final scheme = NotificationConstants.appUrlScheme;
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://ai'),
        equals(AppRoutes.ai),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme:///ai'),
        equals(AppRoutes.ai),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://ai?prompt=test'),
        equals('${AppRoutes.ai}?prompt=test'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://payment'),
        equals(AppRoutes.payment),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://payment?status=success&session_id=cs_123'),
        equals('${AppRoutes.payment}?status=success&session_id=cs_123'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://profile'),
        equals(AppRoutes.profile),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://settings'),
        equals(AppRoutes.settings),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://atoms/atom-uuid-123'),
        equals('${AppRoutes.atomDetail}?atom_id=atom-uuid-123'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://spaces/Space-Abc-1'),
        equals('${AppRoutes.molecule}?molecule_id=Space-Abc-1'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://molecules/space-99'),
        equals('${AppRoutes.molecule}?molecule_id=space-99'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://contacts/contact-42'),
        equals('${AppRoutes.agenda}?tab=people&contact_id=contact-42'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://agenda?tab=reminders'),
        equals('${AppRoutes.agenda}?tab=reminders'),
      );
    });

    test('accepts canonical product scheme and hyphenated flavor variants', () {
      expect(
        AppRoutes.resolveNotificationRoute('atomicos://atoms/atom-uuid-123'),
        equals('${AppRoutes.atomDetail}?atom_id=atom-uuid-123'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('atomicos://contacts/contact-42'),
        equals('${AppRoutes.agenda}?tab=people&contact_id=contact-42'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('atomicos://spaces/Space-Abc-1'),
        equals('${AppRoutes.molecule}?molecule_id=Space-Abc-1'),
      );
      expect(AppRoutes.isAppScheme('atomicos'), isTrue);
      expect(AppRoutes.isAppScheme('atomicos_uat'), isTrue);
      expect(AppRoutes.isAppScheme('atomicos-uat'), isTrue);
      expect(AppRoutes.isAppScheme('atomic_os'), isTrue);
      expect(AppRoutes.isAppScheme('atomic-os-uat'), isTrue);
      expect(AppRoutes.isAppScheme('https'), isFalse);
    });

    test('normalizes missing leading slash, singular entity paths, and punctuation', () {
      expect(
        AppRoutes.resolveNotificationRoute('atoms/atom-123'),
        equals('${AppRoutes.atomDetail}?atom_id=atom-123'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/atom/atom-456.'),
        equals('${AppRoutes.atomDetail}?atom_id=atom-456'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('spaces/space-1'),
        equals('${AppRoutes.molecule}?molecule_id=space-1'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/space/space-2'),
        equals('${AppRoutes.molecule}?molecule_id=space-2'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/molecule/space-3'),
        equals('${AppRoutes.molecule}?molecule_id=space-3'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('/neuron/space-4'),
        equals('${AppRoutes.molecule}?molecule_id=space-4'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('contacts/contact-1'),
        equals('${AppRoutes.agenda}?tab=people&contact_id=contact-1'),
      );
      expect(
        AppRoutes.resolveNotificationRoute('<atomicos://atoms/atom-wrapped>)'),
        equals('${AppRoutes.atomDetail}?atom_id=atom-wrapped'),
      );
    });

    test('rejects unrecognized schemes or invalid routes', () {
      final scheme = NotificationConstants.appUrlScheme;
      expect(AppRoutes.resolveNotificationRoute('https://evil.com'), isNull);
      expect(AppRoutes.resolveNotificationRoute('2026-12-09'), isNull);
      expect(AppRoutes.resolveNotificationRoute('invalid_$scheme://ai'), isNull);
      expect(AppRoutes.resolveNotificationRoute('custom://ai'), isNull);
      expect(
        AppRoutes.resolveNotificationRoute('$scheme://unknown_route'),
        equals(AppRoutes.home),
      );
      expect(AppRoutes.resolveNotificationRoute(''), isNull);
      expect(AppRoutes.resolveNotificationRoute(null), isNull);
    });

    testWidgets(
      'AppMarkdown link inside AppPage fires onTapLink even alongside focused TextField',
      (tester) async {
        String? tappedHref;
        final focusNode = FocusNode();
        addTearDown(focusNode.dispose);

        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('en', 'US'),
            theme: Design.theme.light,
            home: AppPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppMarkdown(
                    data: 'See [Weekly Sync](/atoms/atom-123) for notes.',
                  ),
                  TextField(focusNode: focusNode),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        focusNode.requestFocus();
        await tester.pump();

        // Tap inside AppMarkdown widget center (where the inline link sits).
        await tester.tap(
          find.byType(AppMarkdown),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        // Also explicitly verify custom handler via AppMarkdown directly.
        await tester.pumpWidget(
          GetMaterialApp(
            translations: AppTranslations(),
            locale: const Locale('en', 'US'),
            theme: Design.theme.light,
            home: AppPage(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppMarkdown(
                    data: '[WeeklySync](/atoms/atom-123)',
                    onTapLink: (href) => tappedHref = href,
                  ),
                  TextField(focusNode: focusNode),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        focusNode.requestFocus();
        await tester.pump();
        await tester.tapAt(tester.getCenter(find.byType(AppMarkdown)));
        await tester.pumpAndSettle();

        expect(tappedHref, equals('/atoms/atom-123'));
      },
    );
  });
}
