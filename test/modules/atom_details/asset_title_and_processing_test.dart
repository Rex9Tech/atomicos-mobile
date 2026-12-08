// test/modules/atom_details/asset_title_and_processing_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/models/asset.model.dart';
import 'package:atomicos_mobile/modules/atom_details/controllers/atom_details.controller.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/services/category.service.dart';
import 'package:atomicos_mobile/services/media.service.dart';

import '../../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.put<HomeService>(FakeHomeService());
    Get.put<MediaService>(FakeMediaService());
    Get.put<CategoryService>(FakeCategoryService());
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
}
