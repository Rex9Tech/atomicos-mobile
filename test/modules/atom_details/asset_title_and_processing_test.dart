// test/modules/atom_details/asset_title_and_processing_test.dart
import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/models/asset.model.dart';
import 'package:atomicos_mobile/models/media_upload.model.dart';
import 'package:atomicos_mobile/modules/ai/ai.dart';
import 'package:atomicos_mobile/modules/atom_details/controllers/atom_details.controller.dart';
import 'package:atomicos_mobile/modules/atom_details/pages/atom_details.page.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/services/category.service.dart';
import 'package:atomicos_mobile/services/media.service.dart';
import 'package:atomicos_mobile/services/media_upload.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../../mocks/test_services.dart';

class _EmptyTransport implements UploadTransport {
  @override
  void registerCallbacks({
    required String group,
    required void Function(TaskStatusUpdate update) onStatus,
    required void Function(TaskProgressUpdate update) onProgress,
  }) {}

  @override
  Future<void> configure() async {}

  @override
  Future<void> start() async {}

  @override
  Future<bool> enqueue(Task task) async => true;

  @override
  Future<void> cancelTasksWithIds(List<String> ids) async {}

  @override
  Future<TaskRecord?> recordForId(String taskId) async => null;

  @override
  Future<void> trackTasks(String group) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en', 'US');
    Get.put<HomeService>(FakeHomeService());
    Get.put<AiService>(FakeAiService());
    Get.put<MediaService>(FakeMediaService());
    Get.put<CategoryService>(FakeCategoryService());
    Get.put<StorageService>(FakeStorageService());
  });

  tearDown(Get.reset);

  test('cleanTitle strips storage paths, prefixes, UUIDs, and timestamps', () {
    const rawKey =
        'prod/user/dc19156e-8c86-4a50-acee-51ba9ff5e28d/general_nova_transfer_pack_1796750211.pdf';

    expect(
      AssetModel.cleanTitle(name: rawKey, format: 'doc', type: 'general'),
      'Nova Transfer Pack',
    );
    expect(
      AssetModel.cleanTitle(
        name: 'prod/user/dc19156e-8c86-4a50-acee-51ba9ff5e28d.pdf',
        format: 'doc',
      ),
      'Document',
    );

    final atomAsset = AtomAssetModel.fromJson(const {
      'id': 'asset-1',
      'name': rawKey,
      'url': 'https://s3.example.com/nova.pdf',
      'type': 'general',
      'format': 'doc',
    });
    expect(atomAsset.readableTitle, 'Nova Transfer Pack');
  });

  test('isAiProcessing does not hang on draft doc assets and respects processing status', () {
    final controller = AtomDetailsController();
    controller.atomId.value = 'atom-doc';
    controller.atom.value = AtomModel.fromJson(const {
      'id': 'atom-doc',
      'title': 'Nova Transfer Pack',
      'source': 'asset',
      'status': 'draft',
      'assets': [
        {
          'id': 'asset-1',
          'name': 'general_nova_transfer_pack_1796750211.pdf',
          'url': 'https://s3.example.com/nova.pdf',
          'type': 'general',
          'format': 'doc',
        },
      ],
    });
    expect(controller.isAiProcessing, isFalse);

    controller.atom.value = AtomModel.fromJson(const {
      'id': 'atom-doc',
      'title': 'Nova Transfer Pack',
      'source': 'asset',
      'status': 'processing',
    });
    expect(controller.isAiProcessing, isTrue);
  });

  testWidgets('Files tab renders inline processing/failed upload cards and locks date chip when completed', (
    tester,
  ) async {
    final uploads = Get.put<MediaUploadService>(
      MediaUploadService(transport: _EmptyTransport()),
    );

    final controller = AtomDetailsController();
    Get.put<AtomDetailsController>(controller);
    controller.atomId.value = 'atom-files-1';
    controller.isLoading.value = false;
    controller.hasError.value = false;
    controller.atom.value = AtomModel.fromJson({
      'id': 'atom-files-1',
      'title': 'QA Review Note',
      'source': 'note',
      'status': 'completed',
      'meeting_started_at': '2026-12-17T03:09:00Z',
      'summary_blocks': const [
        {'type': 'summary', 'text': 'Finished QA summary.'},
      ],
      'created_at': '2026-12-17T03:09:00Z',
      'updated_at': '2026-12-17T03:10:00Z',
    });
    controller.resolveMeetingDate();
    controller.activeTab.value = 3; // Files tab

    uploads.entries['task-up-1'] = MediaUploadModel(
      taskId: 'task-up-1',
      name: 'QA_Plan.pdf',
      displayName: 'QA_Plan.pdf',
      type: 'attachment',
      folder: 'atoms',
      followUpType: 'attach_to_atom',
      atomId: 'atom-files-1',
      state: 'uploading',
      createdAt: DateTime.now(),
    );
    uploads.entries['task-fail-1'] = MediaUploadModel(
      taskId: 'task-fail-1',
      name: 'Broken_Scan.pdf',
      displayName: 'Broken_Scan.pdf',
      type: 'attachment',
      folder: 'atoms',
      followUpType: 'attach_to_atom',
      atomId: 'atom-files-1',
      state: 'failed',
      errorMessage: 'Upload failed',
      createdAt: DateTime.now(),
    );
    uploads.entries.refresh();

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.dark,
        home: AtomDetailsPage(controller: controller),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // Completed atom locks the date chip (no AppNeumoPressable ancestor on calendar icon).
    expect(
      find.ancestor(
        of: find.byIcon(Design.icons.calendar),
        matching: find.byType(AppNeumoPressable),
      ),
      findsNothing,
    );

    // Files tab renders inline uploading & failed cards instead of "No files yet".
    expect(find.text('QA_Plan.pdf'), findsOneWidget);
    expect(find.text(AppLocales.media.uploading.tr), findsOneWidget);
    expect(find.text('Broken_Scan.pdf'), findsOneWidget);
    expect(find.text(AppLocales.atom.retry.tr), findsOneWidget);
    expect(find.text(AppLocales.ai.noAssets.tr), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    controller.onClose();
    uploads.onClose();
  });
}
