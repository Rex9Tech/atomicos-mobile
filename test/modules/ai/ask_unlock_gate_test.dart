import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/ai/helpers/ask_with_neuron.helper.dart';
import 'package:atomicos_mobile/modules/home/data/models/category.model.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.put<CategoryService>(FakeCategoryService());
    Get.put<HomeService>(FakeHomeService());
  });

  tearDown(Get.reset);

  testWidgets('askWithNeuronPicker shows unlock sheet when workspace has 0 atoms', (
    tester,
  ) async {
    Get.find<CategoryService>().categories.assignAll(const [
      CategoryModel(id: 'cat-1', name: 'General', atomsCount: 0),
    ]);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    await tester.pumpAndSettle();

    expect(hasWorkspaceAtoms(), isFalse);

    askWithNeuronPicker();
    await tester.pumpAndSettle();

    expect(find.text('Unlocks With Your First Note'), findsOneWidget);
    expect(find.text('Ask Unlocks With Your First Capture'), findsOneWidget);
  });

  testWidgets(
    'askWithNeuronPicker routes shared initialPrompt instead of locking when workspace has 0 atoms',
    (tester) async {
      dynamic capturedArgs;

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          theme: Design.theme.light,
          home: const Scaffold(body: SizedBox()),
          getPages: [
            GetPage(
              name: AppRoutes.ai,
              page: () {
                capturedArgs = Get.arguments;
                return const Scaffold(body: SizedBox());
              },
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await askWithNeuronPicker(initialPrompt: 'Shared meeting notes');
      await tester.pumpAndSettle();

      expect(find.text('Unlocks With Your First Note'), findsNothing);
      expect(capturedArgs, {
        'mode': 'ask',
        'initial_prompt': 'Shared meeting notes',
      });
    },
  );

  testWidgets(
    'askWithNeuronPicker opens global Ask directly without blocking on neuron picker when workspace has atoms',
    (tester) async {
      dynamic capturedArgs;
      Get.find<CategoryService>().categories.assignAll(const [
        CategoryModel(id: 'cat-1', name: 'Engineering', atomsCount: 3),
      ]);

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          theme: Design.theme.light,
          home: const Scaffold(body: SizedBox()),
          getPages: [
            GetPage(
              name: AppRoutes.ai,
              page: () {
                capturedArgs = Get.arguments;
                return const Scaffold(body: SizedBox());
              },
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await askWithNeuronPicker();
      await tester.pumpAndSettle();

      expect(capturedArgs, {'mode': 'ask'});
    },
  );
}
