// test/design/components/app_markdown_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  Widget wrap(Widget child) {
    return GetMaterialApp(
      translations: AppTranslations(),
      locale: const Locale('en', 'US'),
      theme: Design.theme.light,
      home: AppPage(
        dismissKeyboardOnTap: true,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }

  testWidgets('tapping markdown link inside AppPage fires onTapLink', (
    tester,
  ) async {
    String? tappedHref;

    await tester.pumpWidget(
      wrap(
        AppMarkdown(
          data: 'Review [Meeting](atomicos://atoms/atom-1) details.',
          onTapLink: (href) => tappedHref = href,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tapOnText(find.textRange.ofSubstring('Meeting'));
    await tester.pumpAndSettle();

    expect(tappedHref, 'atomicos://atoms/atom-1');
  });

  testWidgets(
    'normalizes legacy backtick-wrapped and angle-bracket links for tapping',
    (tester) async {
      final tapped = <String?>[];

      await tester.pumpWidget(
        wrap(
          AppMarkdown(
            data:
                'Contact `[Harris](/contacts/contact-7)` in [Space](<atomicos://spaces/space-2>).',
            onTapLink: tapped.add,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tapOnText(find.textRange.ofSubstring('Harris'));
      await tester.tapOnText(find.textRange.ofSubstring('Space'));
      await tester.pumpAndSettle();

      expect(tapped, equals(['/contacts/contact-7', 'atomicos://spaces/space-2']));
    },
  );
}
