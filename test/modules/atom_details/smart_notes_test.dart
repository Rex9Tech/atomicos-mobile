import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/ai.dart';
import 'package:atomicos_mobile/modules/atom_details/controllers/atom_details.controller.dart';
import 'package:atomicos_mobile/modules/atom_details/pages/atom_details.page.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/services/category.service.dart';
import 'package:atomicos_mobile/services/media.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../../mocks/test_services.dart';

class _SmartNotesHomeService extends FakeHomeService {
  _SmartNotesHomeService(this.current);

  AtomModel current;
  final List<String> savedNotes = [];

  @override
  Future<ApiResponse<AtomModel>> saveNote({
    required String atomId,
    required String note,
  }) async {
    savedNotes.add(note);
    current = AtomModel(
      id: current.id,
      title: current.title,
      source: current.source,
      status: current.status,
      note: note,
      summaryBlocks: current.summaryBlocks,
      metadata: current.metadata,
      createdAt: current.createdAt,
      updatedAt: current.updatedAt,
    );
    return ApiResponse.success(
      message: 'Note saved',
      statusCode: 200,
      data: current,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _SmartNotesHomeService home;
  late AtomDetailsController controller;

  AtomModel buildAtom({
    String? note,
    List<String>? smartNotes,
    List summaryBlocks = const [],
  }) {
    return AtomModel.fromJson({
      'id': 'atom-smart-1',
      'title': 'Weekly Sync',
      'source': 'meeting',
      'status': 'completed',
      'note': note,
      'summary_blocks': summaryBlocks,
      'metadata': {
        'smart_notes': ?smartNotes,
      },
      'created_at': '2026-12-16T02:00:00Z',
      'updated_at': '2026-12-16T02:10:00Z',
    });
  }

  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en', 'US');
    home = _SmartNotesHomeService(buildAtom());
    Get.put<HomeService>(home);
    Get.put<AiService>(FakeAiService());
    Get.put<MediaService>(FakeMediaService());
    Get.put<CategoryService>(FakeCategoryService());
    Get.put<StorageService>(FakeStorageService());
    controller = AtomDetailsController();
    Get.put<AtomDetailsController>(controller);
    controller.atomId.value = 'atom-smart-1';
    controller.hasError.value = false;
    controller.isLoading.value = false;
  });

  tearDown(Get.reset);

  test('AtomModel.smartNotes trims strings and ignores blanks or nulls', () {
    final model = buildAtom(
      smartNotes: ['  Budget \$15k approved  ', '  ', 'API launch May 12'],
    );
    expect(model.smartNotes, ['Budget \$15k approved', 'API launch May 12']);

    final emptyModel = buildAtom();
    expect(emptyModel.smartNotes, isEmpty);
  });

  Future<void> pumpDetailsPage(WidgetTester tester, AtomModel model) async {
    tester.view.physicalSize = const Size(1125, 2436); // 375 x 812 @3x
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    home.current = model;
    controller.atom.value = model;
    controller.activeTab.value = 2; // Note tab

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const AtomDetailsPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Note tab displays Smart Notes and Your Notes separately without overwriting', (
    tester,
  ) async {
    final model = buildAtom(
      smartNotes: ['Budget cap \$15k approved', 'Harris owns May 12 rollout'],
      note: 'Ask finance about tax invoice',
      summaryBlocks: [
        {'type': 'summary', 'text': 'Confirmed Q2 budget.'},
      ],
    );

    await pumpDetailsPage(tester, model);

    expect(find.text(AppLocales.atom.smartNotes.tr), findsOneWidget);
    expect(find.text('Budget cap \$15k approved'), findsOneWidget);
    expect(find.text('Harris owns May 12 rollout'), findsOneWidget);
    expect(find.text(AppLocales.atom.yourNotes.tr), findsOneWidget);
    expect(find.text('Ask finance about tax invoice'), findsOneWidget);
    expect(find.text(AppLocales.atom.smartNotesHint.tr), findsOneWidget);

    await tester.tap(find.byTooltip(AppLocales.atom.editNote.tr));
    await tester.pumpAndSettle();

    expect(find.text(AppLocales.atom.smartNotesEditHint.tr), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'Updated manual meeting note',
    );
    await tester.tap(find.text(AppLocales.create.saveNote.tr));
    await tester.pumpAndSettle();

    expect(home.savedNotes, ['Updated manual meeting note']);
    expect(controller.atom.value?.note, 'Updated manual meeting note');
    expect(
      controller.atom.value?.smartNotes,
      ['Budget cap \$15k approved', 'Harris owns May 12 rollout'],
    );
    expect(find.text('Budget cap \$15k approved'), findsOneWidget);
    expect(find.text('Updated manual meeting note'), findsOneWidget);
  });
}
