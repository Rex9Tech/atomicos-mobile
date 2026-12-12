// test/modules/ai/controllers/molecule_chat_test.dart
//
// One chat per molecule: asking about a molecule opens (or reuses) that
// molecule's own conversation; plain rooms drop any stale molecule context.
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/ai.dart';
import 'package:atomicos_mobile/modules/home/data/models/models.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAiService fakeAi;
  late AiController controller;

  AiRoomModel room(
    String id,
    String title, {
    String? categoryId,
    int messageCount = 0,
  }) => AiRoomModel(
    id: id,
    title: title,
    messageCount: messageCount,
    createdAt: '2026-10-06T00:00:00Z',
    updatedAt: '2026-10-06T00:00:00Z',
    processing: false,
    categoryId: categoryId,
  );

  setUp(() {
    Get.testMode = true;
    fakeAi = FakeAiService();
    Get.put<AiService>(fakeAi);
    Get.put<SpeechService>(FakeSpeechService());
    Get.put<PermissionService>(FakePermissionService());
    Get.put<RecordingService>(FakeRecordingService());
    Get.put<HomeService>(FakeHomeService());
    Get.put<CategoryService>(FakeCategoryService());
    controller = Get.put(AiController());
  });

  tearDown(Get.reset);

  test('openMoleculeChat asks the server for the molecule room and opens it',
      () async {
    const molecule = CategoryModel(id: 'cat-1', name: 'General');
    fakeAi.createRoomResponse = ApiResponse.success(
      message: 'ok',
      statusCode: 201,
      data: room('room-cat-1', 'General', categoryId: 'cat-1'),
    );

    await controller.openMoleculeChat(molecule);
    await Future<void>.delayed(const Duration(milliseconds: 5));

    expect(fakeAi.lastCreateRoomRequest?.categoryId, 'cat-1');
    expect(controller.currentRoomId.value, 'room-cat-1');
    expect(controller.contextMolecule.value?.id, 'cat-1');
    expect(controller.currentMoleculeName.value, 'General');
  });

  test('selectRoom clears the molecule context for plain chats', () async {
    controller.contextMolecule.value =
        const CategoryModel(id: 'cat-9', name: 'Stale');

    controller.selectRoom(room('room-plain', 'Plain chat'));
    await Future<void>.delayed(Duration.zero);

    expect(controller.currentRoomId.value, 'room-plain');
    expect(controller.contextMolecule.value, isNull);
    expect(controller.currentMoleculeName.value, isNull);
  });

  test('selectRoom re-pins the molecule for a molecule room', () async {
    controller.selectRoom(room('room-cat-2', 'Nova', categoryId: 'cat-2'));
    await Future<void>.delayed(const Duration(milliseconds: 5));

    expect(controller.contextMolecule.value?.id, 'cat-2');
    expect(controller.currentMoleculeName.value, 'Nova');
  });

  test('a notification tap opens the related room and pins its molecule',
      () async {
    await controller.openNotificationRoom(
      roomId: 'room-9',
      moleculeId: 'cat-9',
      moleculeName: 'General',
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));

    expect(controller.currentRoomId.value, 'room-9');
    expect(controller.currentMoleculeName.value, 'General');
  });

  test('the chat request carries the atom pointer', () {
    const request = AiChatRequest(
      message: 'Summarize this',
      atomId: 'atom-1',
      atomTitle: 'Live meeting',
    );

    expect(request.toJson()['atom_id'], 'atom-1');
    expect(request.toJson()['atom_title'], 'Live meeting');
  });

  test('ask-atom via the neuron picker keeps the atom pinned', () async {
    const molecule = CategoryModel(id: 'cat-1', name: 'General');
    fakeAi.createRoomResponse = ApiResponse.success(
      message: 'ok',
      statusCode: 201,
      data: room('room-cat-1', 'General', categoryId: 'cat-1'),
    );
    controller.contextAtom.value = AtomModel(
      id: 'atom-1',
      title: 'Live meeting',
      source: 'note',
      status: 'ready',
      createdAt: '2026-10-06T00:00:00Z',
      updatedAt: '2026-10-06T00:00:00Z',
    );

    await controller.openMoleculeChat(molecule, keepAtomContext: true);
    await Future<void>.delayed(const Duration(milliseconds: 5));

    expect(
      controller.contextAtom.value?.id,
      'atom-1',
      reason: 'the ask is about this atom - it must survive the room switch',
    );
    expect(controller.contextMolecule.value?.id, 'cat-1');
    expect(controller.currentRoomId.value, 'room-cat-1');
  });

  test('a plain molecule open still drops a stale atom context', () async {
    const molecule = CategoryModel(id: 'cat-2', name: 'Nova');
    fakeAi.createRoomResponse = ApiResponse.success(
      message: 'ok',
      statusCode: 201,
      data: room('room-cat-2', 'Nova', categoryId: 'cat-2'),
    );
    controller.contextAtom.value = AtomModel(
      id: 'atom-stale',
      title: 'Stale atom',
      source: 'note',
      status: 'ready',
      createdAt: '2026-10-06T00:00:00Z',
      updatedAt: '2026-10-06T00:00:00Z',
    );

    await controller.openMoleculeChat(molecule);
    await Future<void>.delayed(const Duration(milliseconds: 5));

    expect(controller.contextAtom.value, isNull);
    expect(controller.contextMolecule.value?.id, 'cat-2');
  });

  test('createNewRoom in a Space requests a separate thread via create_new',
      () async {
    controller.contextMolecule.value =
        const CategoryModel(id: 'cat-1', name: 'Product');
    controller.currentMoleculeName.value = 'Product';
    fakeAi.createRoomResponse = ApiResponse.success(
      message: 'ok',
      statusCode: 201,
      data: AiRoomModel.fromJson({
        'id': 'room-cat-new',
        'title': 'Product',
        'message_count': 0,
        'created_at': '2026-10-06T00:00:00Z',
        'updated_at': '2026-10-06T00:00:00Z',
        'processing': false,
        'category_id': 'cat-1',
        'category_name': 'Product',
        'topic_key': 'contact:harris@example.com',
      }),
    );

    await controller.createNewRoom();

    expect(fakeAi.lastCreateRoomRequest?.categoryId, 'cat-1');
    expect(fakeAi.lastCreateRoomRequest?.createNew, isTrue);
    expect(controller.currentRoomId.value, 'room-cat-new');
    expect(fakeAi.lastCreateRoomRequest?.toJson()['create_new'], isTrue);
    final renamed = controller.rooms.first.copyWith(title: 'Renamed Thread');
    expect(renamed.categoryId, 'cat-1');
    expect(renamed.categoryName, 'Product');
    expect(renamed.topicKey, 'contact:harris@example.com');
  });
}
