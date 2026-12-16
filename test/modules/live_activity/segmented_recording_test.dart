import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/models/models.dart';
import 'package:atomicos_mobile/modules/ai/services/recording.service.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/modules/live_activity/live_activity.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';
import 'package:atomicos_mobile/services/media.service.dart';
import 'package:atomicos_mobile/services/media_upload.service.dart';
import 'package:atomicos_mobile/services/permission.service.dart';
import 'package:atomicos_mobile/services/push_notification.service.dart';
import 'package:atomicos_mobile/services/recording_session.service.dart';
import 'package:atomicos_mobile/services/socket.service.dart';
import 'package:atomicos_mobile/services/speech.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../../mocks/test_services.dart';

class _SegmentPathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _SegmentPathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => '$root/tmp';
}

class _FakeSessionService extends RecordingSessionService {
  @override
  Future<void> start({required String title}) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> markRunning(String elapsed) async {}

  @override
  Future<void> markPaused(String elapsed) async {}
}

class _SpyRecordingApiService extends ApiService {
  final List<({String url, dynamic body})> postCalls = [];
  final List<String> multipartUrls = [];
  int initStatusCode = 200;
  int multipartStatusCode = 200;

  @override
  void onInit() {}

  @override
  Future<Response<T>> post<T>(
    String? url,
    dynamic body, {
    String? contentType,
    Decoder<T>? decoder,
    Map<String, String>? headers,
    Map<String, dynamic>? query,
    Progress? uploadProgress,
    bool showLoading = true,
  }) async {
    postCalls.add((url: url ?? '', body: body));
    if (url == ServerRoutes.assetUploadsInit) {
      return Response<dynamic>(
        statusCode: initStatusCode,
        body: {
          'status': {
            'code': initStatusCode,
            'success': false,
            'message': 'Fallback or error',
          },
        },
      ) as Response<T>;
    }
    return Response<dynamic>(
      statusCode: 200,
      body: {
        'status': {'code': 200, 'success': true, 'message': 'OK'},
        'data': {'recording_id': 'rec-1', 'total_segments': 1},
      },
    ) as Response<T>;
  }

  @override
  Future<Response<T>> postMultipart<T>(
    String url,
    FormData form, {
    bool showLoading = false,
    Progress? uploadProgress,
  }) async {
    multipartUrls.add(url);
    if (multipartStatusCode >= 400) {
      return Response<dynamic>(
        statusCode: multipartStatusCode,
        body: {
          'status': {
            'code': multipartStatusCode,
            'success': false,
            'message': 'Offline',
          },
        },
      ) as Response<T>;
    }
    return Response<dynamic>(
      statusCode: 200,
      body: {
        'status': {'code': 200, 'success': true, 'message': 'Uploaded'},
        'data': {
          'id': 'ast-501-fallback',
          'name': 'recording_segment_0.wav',
          'url': 'https://example.com/seg0.wav',
          'type': 'general',
          'source': 'upload',
          'status': 'ready',
          'size_bytes': 128,
        },
      },
    ) as Response<T>;
  }
}

class _QueueingUploadTransport implements UploadTransport {
  final List<UploadTask> enqueued = [];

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
  Future<bool> enqueue(UploadTask task) async {
    enqueued.add(task);
    return true;
  }

  @override
  Future<void> cancelTasksWithIds(List<String> ids) async {}

  @override
  Future<TaskRecord?> recordForId(String taskId) async => null;

  @override
  Future<void> trackTasks(String group) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() {
    Get.testMode = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (call) async => null,
        );
    tempDir = Directory.systemTemp.createTempSync('segmented_rec_test_');
    PathProviderPlatform.instance = _SegmentPathProvider(tempDir.path);
  });

  tearDown(() {
    LiveActivityController.teardownTimeout = const Duration(seconds: 12);
    LiveActivityController.uploadWaitTimeout = const Duration(seconds: 20);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          null,
        );
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
    Get.reset();
  });

  test('SpeechService.rotateCapture seals old WAV header cleanly and opens new segment', () async {
    final storage = FakeStorageService();
    Get.put<ApiService>(_SpyRecordingApiService());
    Get.put<PermissionService>(FakePermissionService());
    Get.put<StorageService>(storage);
    Get.put<SocketService>(FakeSocketService());
    final speech = SpeechService();

    final seg0 = '${tempDir.path}/seg0.wav';
    final seg1 = '${tempDir.path}/seg1.wav';

    await speech.openCaptureForTest(seg0);
    final pcm0 = Uint8List.fromList(List<int>.filled(320, 7));
    speech.writeCaptureForTest(pcm0);

    final rotated = await speech.rotateCapture(seg1);
    expect(rotated, equals(seg0));

    final seg0Bytes = File(seg0).readAsBytesSync();
    expect(seg0Bytes.length, equals(44 + 320));
    expect(String.fromCharCodes(seg0Bytes.sublist(0, 4)), equals('RIFF'));
    final dataLen = seg0Bytes[40] |
        (seg0Bytes[41] << 8) |
        (seg0Bytes[42] << 16) |
        (seg0Bytes[43] << 24);
    expect(dataLen, equals(320));

    final pcm1 = Uint8List.fromList(List<int>.filled(160, 9));
    speech.writeCaptureForTest(pcm1);
    final finalPath = await speech.finishCapture();
    expect(finalPath, equals(seg1));
    expect(File(seg1).lengthSync(), equals(44 + 160));
  });

  test('RecordingService sends canonical registerSegment and appendTranscripts payloads', () async {
    final api = _SpyRecordingApiService();
    Get.put<ApiService>(api);
    final service = Get.put(RecordingService());

    final segRes = await service.registerSegment(
      'rec-42',
      assetId: 'asset-seg-0',
      sequenceIndex: 0,
      durationSecs: 300,
      startedAtSecs: 0,
      endedAtSecs: 300,
      isFinal: true,
    );
    expect(segRes.success, isTrue);
    expect(api.postCalls.last.url, equals(ServerRoutes.recordingSegments('rec-42')));
    expect(api.postCalls.last.body[RecordingKeys.assetId], equals('asset-seg-0'));
    expect(api.postCalls.last.body[RecordingKeys.isFinal], isTrue);

    final trRes = await service.appendTranscripts(
      'rec-42',
      sequenceIndex: 2,
      text: 'Incremental transcript chunk',
      startedAtSecs: 90,
      endedAtSecs: 135,
    );
    expect(trRes.success, isTrue);
    expect(api.postCalls.last.url, equals(ServerRoutes.recordingTranscripts('rec-42')));
    expect(api.postCalls.last.body[RecordingKeys.sequenceIndex], equals(2));
    expect(api.postCalls.last.body[RecordingKeys.text], equals('Incremental transcript chunk'));
  });

  test('LiveActivityController flushes transcript deltas and rotates segments cleanly', () async {
    final fakeRecording = FakeRecordingService();
    fakeRecording.finishResponse = ApiResponse.success(
      message: 'Finished',
      statusCode: 200,
      data: RecordingModel.fromJson({
        'id': 'rec-seg-1',
        'atom_id': 'atom-seg-1',
      }),
    );
    final fakeSpeech = FakeSpeechService();
    Get.put<RecordingService>(fakeRecording);
    Get.put<SpeechService>(fakeSpeech);
    Get.put<MediaService>(FakeMediaService());
    Get.put<HomeService>(FakeHomeService());
    Get.put<RecordingSessionService>(_FakeSessionService());
    Get.put<SocketService>(FakeSocketService());
    Get.put<PushNotificationService>(FakePushNotificationService());

    final seg0File = File('${tempDir.path}/rotated_0.wav')
      ..writeAsBytesSync(List<int>.filled(44 + 6400, 1));
    final tailFile = File('${tempDir.path}/tail_1.wav')
      ..writeAsBytesSync(List<int>.filled(44 + 3200, 2));
    fakeSpeech.rotateCaptureResultPath = seg0File.path;
    fakeSpeech.captureResultPath = tailFile.path;

    final controller = LiveActivityController();
    controller.recordingId.value = 'rec-seg-1';
    controller.isRecording.value = true;
    controller.elapsedSeconds.value = 300;
    controller.debugSegmentUploadOverride = (path, duration, seq) async => 'asset-$seq';

    fakeSpeech.liveText.value = 'First 45s sentence.';
    await controller.flushTranscriptDeltaForTest();
    expect(fakeRecording.appendTranscriptCalls.length, equals(1));
    expect(
      fakeRecording.appendTranscriptCalls.single['text'],
      equals('First 45s sentence.'),
    );

    fakeSpeech.liveText.value = 'First 45s sentence. Second sentence.';
    await controller.rotateSegmentNowForTest();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(fakeRecording.registerSegmentCalls.length, equals(1));
    expect(
      fakeRecording.registerSegmentCalls.first['assetId'],
      equals('asset-0'),
    );
    expect(seg0File.existsSync(), isFalse);

    LiveActivityController.teardownTimeout = const Duration(seconds: 2);
    LiveActivityController.uploadWaitTimeout = const Duration(seconds: 5);
    await controller.finishRecording();

    expect(fakeRecording.registerSegmentCalls.length, equals(2));
    expect(fakeRecording.registerSegmentCalls.last['assetId'], equals('asset-1'));
    expect(fakeRecording.registerSegmentCalls.last['isFinal'], isTrue);
    expect(tailFile.existsSync(), isFalse);
  });

  test('routes segment uploads through MediaService HTTP 501 fallback cleanly', () async {
    final api = _SpyRecordingApiService()..initStatusCode = 501;
    final fakeRecording = FakeRecordingService();
    final fakeSpeech = FakeSpeechService();
    Get.put<ApiService>(api);
    Get.put<MediaService>(MediaService());
    Get.put<RecordingService>(fakeRecording);
    Get.put<SpeechService>(fakeSpeech);
    Get.put<HomeService>(FakeHomeService());
    Get.put<RecordingSessionService>(_FakeSessionService());
    Get.put<SocketService>(FakeSocketService());
    Get.put<PushNotificationService>(FakePushNotificationService());

    final seg0File = File('${tempDir.path}/fallback_0.wav')
      ..writeAsBytesSync(List<int>.filled(44 + 6400, 3));
    fakeSpeech.rotateCaptureResultPath = seg0File.path;

    final controller = LiveActivityController();
    controller.recordingId.value = 'rec-501';
    controller.isRecording.value = true;
    controller.elapsedSeconds.value = 300;

    await controller.rotateSegmentNowForTest();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(api.multipartUrls, contains(ServerRoutes.uploadAsset));
    expect(fakeRecording.registerSegmentCalls.length, equals(1));
    expect(
      fakeRecording.registerSegmentCalls.single['assetId'],
      equals('ast-501-fallback'),
    );
    expect(seg0File.existsSync(), isFalse);
  });

  test('enqueues failed offline segments onto MediaUploadService with register_recording_segment follow-up', () async {
    dotenv.loadFromString(
      envString: 'API_BASE_URL=https://test.atomicos.local\n',
    );
    final storage = FakeStorageService()..setToken('tok_123');
    final transport = _QueueingUploadTransport();
    final api = _SpyRecordingApiService()
      ..initStatusCode = 501
      ..multipartStatusCode = 503;
    final fakeRecording = FakeRecordingService()
      ..finishResponse = ApiResponse.success(
        message: 'Finished',
        statusCode: 200,
        data: RecordingModel.fromJson({
          'id': 'rec-offline-seg',
          'atom_id': 'atom-offline-seg',
        }),
      );
    final fakeSpeech = FakeSpeechService();

    Get.put<StorageService>(storage);
    Get.put<ApiService>(api);
    Get.put<MediaService>(MediaService());
    Get.put<RecordingService>(fakeRecording);
    Get.put<SpeechService>(fakeSpeech);
    Get.put<HomeService>(FakeHomeService());
    Get.put<RecordingSessionService>(_FakeSessionService());
    Get.put<SocketService>(FakeSocketService());
    Get.put<PushNotificationService>(FakePushNotificationService());
    final uploadService = Get.put(MediaUploadService(transport: transport));
    await uploadService.initializeUploader();

    final seg0File = File('${tempDir.path}/offline_0.wav')
      ..writeAsBytesSync(List<int>.filled(44 + 6400, 4));
    final tailFile = File('${tempDir.path}/offline_tail.wav')
      ..writeAsBytesSync(List<int>.filled(44 + 3200, 5));
    fakeSpeech.rotateCaptureResultPath = seg0File.path;
    fakeSpeech.captureResultPath = tailFile.path;

    final controller = LiveActivityController();
    controller.recordingId.value = 'rec-offline-seg';
    controller.isRecording.value = true;
    controller.elapsedSeconds.value = 300;

    await controller.rotateSegmentNowForTest();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(fakeRecording.registerSegmentCalls, isEmpty);

    LiveActivityController.teardownTimeout = const Duration(seconds: 2);
    LiveActivityController.uploadWaitTimeout = const Duration(seconds: 5);
    await controller.finishRecording();

    final segmentEntries = uploadService.entries.values
        .where(
          (entry) =>
              entry.followUpType ==
              MediaUploadConstants.followUpRegisterRecordingSegment,
        )
        .toList()
      ..sort(
        (a, b) =>
            (a.segmentSequenceIndex ?? 0).compareTo(b.segmentSequenceIndex ?? 0),
      );
    expect(segmentEntries.length, equals(2));
    expect(segmentEntries.first.recordingId, equals('rec-offline-seg'));
    expect(segmentEntries.first.segmentSequenceIndex, equals(0));
    expect(segmentEntries.first.segmentIsFinal, isFalse);
    expect(segmentEntries.last.segmentSequenceIndex, equals(1));
    expect(segmentEntries.last.segmentIsFinal, isTrue);
  });
}
