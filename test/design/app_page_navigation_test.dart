import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Get.reset);

  testWidgets('AppPage sets PopScope canPop=true on pushed routes and invokes onPopped', (
    tester,
  ) async {
    var poppedCalled = false;

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AppPage(
                        title: 'Details',
                        showBackButton: true,
                        onPopped: () => poppedCalled = true,
                        child: const Text('Child'),
                      ),
                    ),
                  );
                },
                child: const Text('Push'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Push'));
    await tester.pumpAndSettle();

    final popScope = tester.widget<PopScope>(find.byType(PopScope));
    expect(popScope.canPop, isTrue);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(poppedCalled, isTrue);
    expect(find.text('Push'), findsOneWidget);
  });

  testWidgets('AppPage keeps canPop=true on root when showExitConfirmation is false', (
    tester,
  ) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const AppPage(
          child: Text('Home'),
        ),
      ),
    );

    final popScope = tester.widget<PopScope>(find.byType(PopScope));
    expect(popScope.canPop, isTrue);
  });

  testWidgets('AppPage blocks pop when allowBack is false', (tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const AppPage(
          allowBack: false,
          child: Text('Locked'),
        ),
      ),
    );

    final popScope = tester.widget<PopScope>(find.byType(PopScope));
    expect(popScope.canPop, isFalse);
  });

  testWidgets('AppNativePageTransition delegates to Theme PageTransitionsTheme', (
    tester,
  ) async {
    final transition = AppNativePageTransition();
    late Widget wrappedChild;

    await tester.pumpWidget(
      MaterialApp(
        theme: Design.theme.light,
        home: Builder(
          builder: (context) {
            wrappedChild = transition.buildTransition(
              context,
              null,
              null,
              kAlwaysCompleteAnimation,
              kAlwaysDismissedAnimation,
              const Text('Page'),
            );
            return wrappedChild;
          },
        ),
      ),
    );

    expect(find.text('Page'), findsOneWidget);
  });
}
