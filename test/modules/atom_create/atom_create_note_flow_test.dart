// test/modules/atom_create/atom_create_note_flow_test.dart
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/services/ai.service.dart';
import 'package:atomicos_mobile/modules/atom_create/atom_create.dart';
import 'package:atomicos_mobile/modules/home/data/models/models.dart';
import 'package:atomicos_mobile/services/category.service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../mocks/test_services.dart';

class _FakeAtomCreateService extends GetxService implements AtomCreateService {
  AtomFromNoteRequest? lastNoteRequest;

  @override
  Future<ApiResponse<AtomModel>> createFromNote(
    AtomFromNoteRequest request,
  ) async {
    lastNoteRequest = request;
    return ApiResponse.success(
      message: 'Created',
      statusCode: 201,
      data: AtomModel(
        id: 'atom-note-1',
        title: request.title,
        source: 'note',
        status: 'completed',
        note: request.note,
        createdAt: '2026-12-16T00:00:00Z',
        updatedAt: '2026-12-16T00:00:00Z',
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAtomCreateService fakeCreate;
  late FakeAiService fakeAi;
  late FakeCategoryService fakeCategories;
  late AtomCreateController controller;

  setUp(() {
    Get.testMode = true;
    fakeCreate = _FakeAtomCreateService();
    fakeAi = FakeAiService();
    fakeCategories = FakeCategoryService();
    Get.put<AtomCreateService>(fakeCreate);
    Get.put<AiService>(fakeAi);
    Get.put<CategoryService>(fakeCategories);
    controller = Get.put(AtomCreateController());
  });

  tearDown(Get.reset);

  test('AtomFromNoteRequest serializes summary and tasks when present and omits empty ones', () {
    const withExtras = AtomFromNoteRequest(
      title: 'Meeting Notes',
      note: 'Send deck to Hysan.',
      summary: 'Concise executive takeaway.',
      tasks: ['Send deck to Hysan', '   ', 'Book Friday follow-up'],
      categoryId: 'space-1',
    );
    expect(withExtras.toJson(), equals({
      AtomKeys.title: 'Meeting Notes',
      AtomKeys.note: 'Send deck to Hysan.',
      AtomKeys.summary: 'Concise executive takeaway.',
      AtomKeys.tasks: ['Send deck to Hysan', 'Book Friday follow-up'],
      CategoryKeys.categoryId: 'space-1',
    }));

    const minimal = AtomFromNoteRequest(
      title: 'Quick Thought',
      note: 'Call Maya',
      summary: '   ',
      tasks: [],
    );
    final json = minimal.toJson();
    expect(json.containsKey(AtomKeys.summary), isFalse);
    expect(json.containsKey(AtomKeys.tasks), isFalse);
  });

  testWidgets('Note mode hides duplicate Generate Summary / Extract Tasks actions across tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1125, 2436);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    controller.selectMode('note');
    controller.noteController.text = 'Finalize budget and share report by Friday.';
    controller.noteSummary.value = 'Budget finalization due Friday.';
    controller.noteTaskItems.assignAll(['Finalize budget', 'Share report']);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const AtomCreatePage(),
      ),
    );
    await tester.pumpAndSettle();

    // Draft tab: summary & tasks already generated, so no redundant Next steps cards.
    expect(find.text('Save Note'), findsOneWidget);
    expect(find.text('Save Action Plan'), findsNothing);
    expect(find.text('Next steps'), findsNothing);
    expect(find.text('Generate Summary'), findsNothing);
    expect(find.text('Extract Tasks'), findsNothing);

    // Switch to Summary tab: shows summary + Regenerate, zero duplicate Generate Summary.
    controller.selectNoteStage('summary');
    await tester.pumpAndSettle();
    expect(find.text('Budget finalization due Friday.'), findsOneWidget);
    expect(find.text('Generate Summary'), findsNothing);
    expect(find.text('Regenerate'), findsOneWidget);

    // Switch to Tasks tab: shows tasks + Regenerate, zero duplicate Extract Tasks.
    controller.selectNoteStage('tasks');
    await tester.pumpAndSettle();
    expect(find.text('Finalize budget'), findsOneWidget);
    expect(find.text('Share report'), findsOneWidget);
    expect(find.text('Extract Tasks'), findsNothing);
    expect(find.text('Save Note'), findsOneWidget);
    expect(find.text('Regenerate'), findsOneWidget);

    // When tasks are cleared, Tasks tab renders exactly one Extract Tasks tile.
    controller.noteTaskItems.clear();
    await tester.pumpAndSettle();
    expect(find.text('Extract Tasks'), findsOneWidget);
  });
}
