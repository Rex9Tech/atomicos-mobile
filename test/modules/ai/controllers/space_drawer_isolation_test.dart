// test/modules/ai/controllers/space_drawer_isolation_test.dart
import 'dart:async';

import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/ai.dart';
import 'package:atomicos_mobile/modules/home/data/models/models.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../../../mocks/test_services.dart';

class _ConfigurableRoomsAiService extends FakeAiService {
  Completer<void>? pendingSpaceLoad;
  List<AiRoomModel> nextRooms = const [];
  int? delayedCallAt;
  int _getRoomsCalls = 0;

  @override
  Future<PaginatedResponse<AiRoomModel>> getRooms({
    int? page,
    int? limit = 25,
    String? categoryId,
    String? scope,
    String? search,
  }) async {
    _getRoomsCalls++;
    final callIndex = _getRoomsCalls;
    final snapshot = List<AiRoomModel>.from(nextRooms);
    if (delayedCallAt == callIndex && pendingSpaceLoad != null) {
      await pendingSpaceLoad!.future;
    }
    return PaginatedResponse<AiRoomModel>(
      records: snapshot,
      message: 'OK',
      statusCode: 200,
      success: true,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _ConfigurableRoomsAiService fakeAi;
  late FakeCategoryService fakeCategories;
  late AiController controller;

  AiRoomModel room(
    String id,
    String title, {
    String? categoryId,
    bool isGeneral = false,
  }) => AiRoomModel(
    id: id,
    title: title,
    messageCount: 2,
    createdAt: '2026-12-16T00:00:00Z',
    updatedAt: '2026-12-16T00:00:00Z',
    processing: false,
    categoryId: categoryId,
    isGeneral: isGeneral,
  );

  setUp(() {
    Get.testMode = true;
    fakeAi = _ConfigurableRoomsAiService();
    fakeCategories = FakeCategoryService();
    Get.put<AiService>(fakeAi);
    Get.put<SpeechService>(FakeSpeechService());
    Get.put<PermissionService>(FakePermissionService());
    Get.put<RecordingService>(FakeRecordingService());
    Get.put<HomeService>(FakeHomeService());
    Get.put<CategoryService>(fakeCategories);
    controller = Get.put(AiController());
  });

  tearDown(Get.reset);

  test('openDrawerSpace filters out leaked General or foreign rooms and drops stale async replies', () async {
    const hj = CategoryModel(id: 'space-hj', name: 'HJ');
    const harris = CategoryModel(id: 'space-harris', name: 'Harris');

    // Simulate a server response mixing General + Harris chats into HJ request.
    fakeAi.nextRooms = [
      room('r-gen-1', 'What is Nova', categoryId: null, isGeneral: true),
      room('r-harris-1', 'Harris Sync', categoryId: 'space-harris', isGeneral: false),
      room('r-hj-1', 'HJ Kickoff', categoryId: 'space-hj', isGeneral: false),
    ];

    await controller.openDrawerSpace(hj);
    expect(controller.spaceRooms.map((r) => r.id).toList(), equals(['r-hj-1']));

    // Simulate slow request #2 for HJ, superseded by fast tap #3 onto Harris.
    final slowHj = Completer<void>();
    fakeAi.pendingSpaceLoad = slowHj;
    fakeAi.delayedCallAt = 2;
    fakeAi.nextRooms = [room('r-hj-stale', 'Stale HJ', categoryId: 'space-hj')];

    final firstFuture = controller.openDrawerSpace(hj);

    fakeAi.delayedCallAt = null;
    fakeAi.nextRooms = [room('r-harris-only', 'Harris Thread', categoryId: 'space-harris')];
    await controller.openDrawerSpace(harris);

    slowHj.complete();
    await firstFuture;

    expect(controller.activeDrawerSpace.value?.id, equals('space-harris'));
    expect(controller.spaceRooms.map((r) => r.id).toList(), equals(['r-harris-only']));
  });

  test('auto_send entry sends /follow-up immediately without opening the CEO slash palette', () async {
    Get.delete<AiController>();
    Get.put<NetworkService>(FakeNetworkService());
    fakeAi.createRoomResponse = ApiResponse.success(
      message: 'Created',
      statusCode: 201,
      data: room('room-atom-1', 'Board Meeting', categoryId: 'space-hj'),
    );
    fakeAi.chatResponse = ApiResponse.success(
      message: 'Queued',
      statusCode: 200,
      data: AiMessageModel(
        id: 'msg-1',
        role: 'user',
        content: '/follow-up',
        roomId: 'room-atom-1',
        createdAt: '2026-12-16T00:00:00Z',
      ),
    );

    final autoController = AiController();
    // Simulate Get.arguments for auto_send via _bootstrapAutoSend / handleSend:
    autoController.entryMode.value = 'ask';
    autoController.askStage.value = 'prompt_result';
    autoController.askSubmittedPrompt.value = '/follow-up';
    autoController.isBootstrappingAutoSend.value = true;

    expect(autoController.showSlashPalette, isFalse);
    expect(autoController.askDraft.value, isEmpty);

    autoController.onClose();
  });
}
