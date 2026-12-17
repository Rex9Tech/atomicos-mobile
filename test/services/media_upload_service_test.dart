import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/services/recording.service.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';
import 'package:atomicos_mobile/services/audio_compression.service.dart';
import 'package:atomicos_mobile/services/direct_upload.service.dart';
import 'package:atomicos_mobile/services/media_upload.service.dart';
import 'package:atomicos_mobile/services/push_notification.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../mocks/test_services.dart';

class _FakePathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _FakePathProvider(this.root);

  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => '$root/tmp';

  @override
  Future<String?> getApplicationDocumentsPath() async => '$root/docs';

  @override
  Future<String?> getLibraryPath() async => '$root/library';
}

class _FakeUploadTransport implements UploadTransport {
  final List<UploadTask> enqueued = [];
  final Map<String, TaskRecord> records = {};

  void Function(TaskStatusUpdate update)? statusCallback;
  void Function(TaskProgressUpdate update)? progressCallback;

  @override
  void registerCallbacks({
    required String group,
    required void Function(TaskStatusUpdate update) onStatus,
    required void Function(TaskProgressUpdate update) onProgress,
  }) {
    statusCallback = onStatus;
    progressCallback = onProgress;
  }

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
  Future<void> cancelTasksWithIds(List<String> ids) async {
    records.removeWhere((key, _) => ids.contains(key));
  }

  @override
  Future<TaskRecord?> recordForId(String taskId) async => records[taskId];

  @override
  Future<void> trackTasks(String group) async {}

  void emitProgress(Task task, double progress) {
    progressCallback?.call(
      TaskProgressUpdate(task, progress, 0, 0),
    );
  }

  void emitStatus(
    Task task,
    TaskStatus status, {
    String? responseBody,
    int? responseStatusCode,
  }) {
    statusCallback?.call(
      TaskStatusUpdate(
        task,
        status,
        null,
        responseBody,
        null,
        responseStatusCode,
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Waits for an async condition with a bounded real-time loop (file IO and
  /// follow-up chains are not pure microtasks).
  Future<void> waitFor(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 5));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) break;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  late Directory tempRoot;
  late FakeStorageService fakeStorage;
  late _FakeUploadTransport fakeTransport;
  late MediaUploadService uploads;

  setUp(() async {
    Get.testMode = true;
    dotenv.loadFromString(
      envString: 'API_BASE_URL=https://test.atomicos.local\n',
    );

    tempRoot = Directory.systemTemp.createTempSync('media_upload_test_');
    PathProviderPlatform.instance = _FakePathProvider(tempRoot.path);

    fakeStorage = FakeStorageService();
    fakeStorage.setToken('tok_123');
    Get.put<StorageService>(fakeStorage);

    Get.put<PushNotificationService>(FakePushNotificationService());

    fakeTransport = _FakeUploadTransport();
    uploads = Get.put(MediaUploadService(transport: fakeTransport));
    await uploads.initializeUploader();
  });

  tearDown(() {
    if (tempRoot.existsSync()) {
      tempRoot.deleteSync(recursive: true);
    }
    Get.reset();
  });

  File createSourceFile([String name = 'demo.mp3']) {
    final file = File('${tempRoot.path}/$name');
    file.writeAsStringSync('payload-bytes');
    return file;
  }

  group('MediaUploadModel', () {
    test('toJson/fromJson round-trip preserves fields', () {
      final original = MediaUploadModel(
        taskId: 'upload_1',
        name: 'meeting.mp3',
        displayName: 'meeting.mp3',
        type: AssetKeys.typeAudio,
        folder: 'recordings',
        durationSecs: 61,
        state: MediaUploadConstants.stateDone,
        progress: 1,
        assetId: 'ast_1',
        atomId: 'atom_9',
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        localPath: '/tmp/upload_1/meeting.mp3',
        createdAt: DateTime.utc(2026, 10, 14, 5),
      );

      final restored = MediaUploadModel.fromJson(original.toJson());

      expect(restored.taskId, 'upload_1');
      expect(restored.type, AssetKeys.typeAudio);
      expect(restored.folder, 'recordings');
      expect(restored.durationSecs, 61);
      expect(restored.state, MediaUploadConstants.stateDone);
      expect(restored.isDone, isTrue);
      expect(restored.assetId, 'ast_1');
      expect(restored.atomId, 'atom_9');
      expect(
        restored.followUpType,
        MediaUploadConstants.followUpAttachToAtom,
      );
    });
  });

  group('MediaUploadService', () {
    test('enqueueUpload copies the file, persists, and builds the task',
        () async {
      final source = createSourceFile();

      final entry = await uploads.enqueueUpload(
        filePath: source.path,
        filename: 'demo.mp3',
        displayName: 'Voice recording',
        type: AssetKeys.typeAudio,
        folder: 'recordings',
        durationSecs: 12,
      );

      expect(entry.state, MediaUploadConstants.stateQueued);
      expect(entry.displayName, 'Voice recording');
      expect(entry.localPath, isNotEmpty);
      expect(File(entry.localPath).existsSync(), isTrue);

      // Persisted through the storage index.
      final index = fakeStorage.getMediaUploadsIndex();
      expect(index, isNotNull);
      expect(index!.containsKey(entry.taskId), isTrue);

      // Task built against the real endpoint with auth + form fields.
      final task = fakeTransport.enqueued.single;
      expect(task.taskId, entry.taskId);
      expect(task.url, contains(ServerRoutes.uploadAsset));
      expect(task.url, startsWith('https://test.atomicos.local'));
      expect(task.httpRequestMethod, 'POST');
      expect(task.fileField, AssetKeys.file);
      expect(task.fields[AssetKeys.type], AssetKeys.typeAudio);
      expect(task.fields[AssetKeys.folder], 'recordings');
      expect(task.fields[AssetKeys.durationSecs], '12');
      expect(
        task.headers[AuthHeaders.authorization],
        '${AppConstants.bearerPrefix}tok_123',
      );
      expect(task.group, MediaUploadConstants.uploadTaskGroup);
      expect(task.retries, 3);
      expect(task.displayName, 'Voice recording');
    });

    test('progress and completion finalize a no-follow-up upload', () async {
      final source = createSourceFile();
      final entry = await uploads.enqueueUpload(
        filePath: source.path,
        filename: 'demo.mp3',
      );
      final task = fakeTransport.enqueued.single;
      final storedPath = entry.localPath;

      fakeTransport.emitProgress(task, 0.5);
      await pumpEventQueue();
      expect(
        uploads.entries[entry.taskId]!.state,
        MediaUploadConstants.stateUploading,
      );
      expect(uploads.entries[entry.taskId]!.progress, closeTo(0.5, 0.001));

      fakeTransport.emitStatus(
        task,
        TaskStatus.complete,
        responseBody:
            '{"status":{"code":200},"data":{"id":"ast_done"}}',
      );
      await waitFor(() => uploads.entries[entry.taskId]!.isDone);
      // Cleanup of the queued copy runs right after the entry flips to done.
      await waitFor(() => !File(storedPath).existsSync());

      final done = uploads.entries[entry.taskId]!;
      expect(done.isDone, isTrue);
      expect(done.assetId, 'ast_done');
      // Queued copy is cleaned up after success.
      expect(File(storedPath).existsSync(), isFalse);
    });

    test('atom_from_asset follow-up runs after completion', () async {
      final source = createSourceFile();
      final entry = await uploads.enqueueUpload(
        filePath: source.path,
        filename: 'demo.mp3',
        followUpType: MediaUploadConstants.followUpAtomFromAsset,
        categoryId: 'cat_1',
        language: 'en',
      );
      uploads.debugFollowUpOverride = (e, assetId) async {
        expect(e.taskId, entry.taskId);
        expect(assetId, 'ast_9');
        return 'atom_42';
      };

      final task = fakeTransport.enqueued.single;
      fakeTransport.emitStatus(
        task,
        TaskStatus.complete,
        responseBody: '{"status":{"code":200},"data":{"id":"ast_9"}}',
      );
      await waitFor(
        () => uploads.entries[entry.taskId]!.isDone,
      );

      final done = uploads.entries[entry.taskId]!;
      expect(done.isDone, isTrue);
      expect(done.atomId, 'atom_42');
    });

    test('follow-up failure keeps the file and retry finishes it', () async {
      final source = createSourceFile();
      final entry = await uploads.enqueueUpload(
        filePath: source.path,
        filename: 'demo.mp3',
        followUpType: MediaUploadConstants.followUpAtomFromAsset,
      );
      uploads.debugFollowUpOverride =
          (e, assetId) async => throw const MediaUploadException('offline');

      final task = fakeTransport.enqueued.single;
      fakeTransport.emitStatus(
        task,
        TaskStatus.complete,
        responseBody: '{"status":{"code":200},"data":{"id":"ast_9"}}',
      );
      await waitFor(
        () => uploads.entries[entry.taskId]!.needsFollowUp,
      );

      final pending = uploads.entries[entry.taskId]!;
      expect(pending.needsFollowUp, isTrue);
      expect(File(pending.localPath).existsSync(), isTrue);
      expect(pending.errorMessage, AppLocales.media.uploadPendingAttach.tr);

      uploads.debugFollowUpOverride = (e, assetId) async => 'atom_77';
      await uploads.retryUpload(entry.taskId);
      await waitFor(() => uploads.entries[entry.taskId]!.isDone);

      expect(uploads.entries[entry.taskId]!.isDone, isTrue);
      expect(uploads.entries[entry.taskId]!.atomId, 'atom_77');
    });

    test('failed upload keeps entry retryable and re-enqueues', () async {
      final source = createSourceFile();
      final entry = await uploads.enqueueUpload(
        filePath: source.path,
        filename: 'demo.mp3',
      );
      final task = fakeTransport.enqueued.single;

      fakeTransport.emitStatus(task, TaskStatus.failed);
      await waitFor(() => uploads.entries[entry.taskId]!.isFailed);

      final failed = uploads.entries[entry.taskId]!;
      expect(failed.isFailed, isTrue);
      expect(File(failed.localPath).existsSync(), isTrue);
      // Raw transport/HTTP text never reaches the user; the copy is actionable.
      expect(failed.errorMessage, AppLocales.media.uploadFailedRetry.tr);

      await uploads.retryUpload(entry.taskId);
      await waitFor(
        () => uploads.entries[entry.taskId]!.state ==
            MediaUploadConstants.stateQueued,
      );

      expect(
        uploads.entries[entry.taskId]!.state,
        MediaUploadConstants.stateQueued,
      );
      expect(fakeTransport.enqueued.length, 2);
    });

    test('compresses recording WAV to M4A asynchronously before enqueueing upload task', () async {
      final wav = File('${tempRoot.path}/recording.wav')
        ..writeAsBytesSync(List<int>.filled(4096, 1));
      AudioCompressionService.debugCompressOverride =
          (inputPath, outputPath, bitRate) async {
        File(outputPath).writeAsBytesSync(List<int>.filled(512, 2));
        return outputPath;
      };
      addTearDown(() => AudioCompressionService.debugCompressOverride = null);

      final entry = await uploads.enqueueUpload(
        filePath: wav.path,
        filename: 'recording.wav',
        folder: 'recordings',
        deleteSourceAfter: true,
      );

      expect(wav.existsSync(), isFalse);
      await waitFor(() => fakeTransport.enqueued.isNotEmpty);

      final updated = uploads.entries[entry.taskId]!;
      expect(updated.name, 'recording.m4a');
      expect(updated.localPath, endsWith('.m4a'));
      expect(File(updated.localPath).existsSync(), isTrue);
      expect(fakeTransport.enqueued.single.filename, endsWith('.m4a'));
    });

    test('marks 413 as terminal, alerts core recording endpoint, and skips non-WAV reconnect retry', () async {
      final fakeRecording = FakeRecordingService();
      Get.put<RecordingService>(fakeRecording);

      final mp3 = createSourceFile('clip.mp3');
      final entry = await uploads.enqueueUpload(
        filePath: mp3.path,
        filename: 'clip.mp3',
        folder: 'recordings',
        durationSecs: 6274,
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        atomId: 'atom-1',
        recordingId: 'rec-413',
      );
      final task = fakeTransport.enqueued.single;

      fakeTransport.emitStatus(
        task,
        TaskStatus.failed,
        responseStatusCode: 413,
      );
      await waitFor(() => uploads.entries[entry.taskId]!.isFailed);
      await waitFor(() => fakeRecording.uploadFailedCalls.isNotEmpty);

      final failed = uploads.entries[entry.taskId]!;
      expect(failed.terminalFailure, isTrue);
      expect(failed.statusCode, 413);
      expect(failed.errorMessage, AppLocales.media.uploadFailedTooLarge.tr);
      expect(fakeRecording.uploadFailedCalls.single['statusCode'], 413);
      expect(fakeRecording.uploadFailedCalls.single['terminal'], isTrue);

      // Reconnect must not infinitely retry permanent non-WAV 413/422 errors.
      await uploads.retryPendingOnReconnect();
      expect(fakeTransport.enqueued.length, 1);
    });

    test('recovers via direct multipart fallback when background upload fails transiently', () async {
      final fakeRecording = FakeRecordingService();
      Get.put<RecordingService>(fakeRecording);

      final m4a = createSourceFile('meeting.m4a');
      final entry = await uploads.enqueueUpload(
        filePath: m4a.path,
        filename: 'meeting.m4a',
        folder: 'recordings',
        durationSecs: 120,
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        atomId: 'atom-99',
        recordingId: 'rec-fallback',
      );
      final storedPath = entry.localPath;

      uploads.debugDirectUploadOverride = (failedEntry) async {
        expect(failedEntry.taskId, entry.taskId);
        return 'ast_direct_1';
      };
      uploads.debugFollowUpOverride = (followEntry, assetId) async {
        expect(assetId, 'ast_direct_1');
        return 'atom-99';
      };

      final task = fakeTransport.enqueued.single;
      fakeTransport.emitStatus(
        task,
        TaskStatus.failed,
        responseStatusCode: 400,
      );

      await waitFor(() => uploads.entries[entry.taskId]!.isDone);
      await waitFor(() => !File(storedPath).existsSync());

      final done = uploads.entries[entry.taskId]!;
      expect(done.isDone, isTrue);
      expect(done.assetId, 'ast_direct_1');
      expect(fakeRecording.uploadFailedCalls, isEmpty);
      expect(File(storedPath).existsSync(), isFalse);
    });

    test('routes files exceeding directUploadThresholdBytes through direct chunked queue without using FileDownloader', () async {
      final directTransport = _FakeUploadTransport();
      final chunkedService = MediaUploadService(
        transport: directTransport,
        directUploadThresholdBytes: 5,
      )..onInit();
      await chunkedService.initializeUploader();

      var directCalls = 0;
      chunkedService.debugDirectUploadOverride = (entry) async {
        directCalls++;
        return 'ast_chunked_1';
      };
      chunkedService.debugFollowUpOverride = (entry, assetId) async {
        expect(assetId, 'ast_chunked_1');
        return 'atom-77';
      };

      final bigFile = createSourceFile('large_recording.m4a');
      final entry = await chunkedService.enqueueUpload(
        filePath: bigFile.path,
        filename: 'large_recording.m4a',
        folder: 'recordings',
        durationSecs: 600,
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        atomId: 'atom-77',
      );
      final storedPath = entry.localPath;

      await waitFor(() => chunkedService.entries[entry.taskId]!.isDone);
      await waitFor(() => !File(storedPath).existsSync());

      expect(directTransport.enqueued, isEmpty);
      expect(directCalls, 1);
      final done = chunkedService.entries[entry.taskId]!;
      expect(done.isDone, isTrue);
      expect(done.assetId, 'ast_chunked_1');
      expect(File(storedPath).existsSync(), isFalse);

      chunkedService.onClose();
    });

    test('registers recording segment on completion and deletes local copy', () async {
      final fakeRecording = FakeRecordingService();
      Get.put<RecordingService>(fakeRecording);

      final segFile = createSourceFile('seg_0.m4a');
      final entry = await uploads.enqueueUpload(
        filePath: segFile.path,
        filename: 'recording_segment_0.m4a',
        type: AssetKeys.typeGeneral,
        folder: 'recordings',
        durationSecs: 300,
        followUpType: MediaUploadConstants.followUpRegisterRecordingSegment,
        atomId: 'atom-seg-9',
        recordingId: 'rec-seg-9',
        segmentSequenceIndex: 0,
        segmentStartedAtSecs: 0,
        segmentEndedAtSecs: 300,
        segmentIsFinal: true,
        deleteSourceAfter: true,
      );
      final storedPath = entry.localPath;

      final task = fakeTransport.enqueued.single;
      fakeTransport.emitStatus(
        task,
        TaskStatus.complete,
        responseBody: '{"data":{"id":"ast_seg_0"}}',
      );

      await waitFor(() => uploads.entries[entry.taskId]!.isDone);
      await waitFor(() => !File(storedPath).existsSync());

      expect(fakeRecording.registerSegmentCalls.length, 1);
      final call = fakeRecording.registerSegmentCalls.single;
      expect(call['id'], 'rec-seg-9');
      expect(call['assetId'], 'ast_seg_0');
      expect(call['sequenceIndex'], 0);
      expect(call['durationSecs'], 300);
      expect(call['startedAtSecs'], 0);
      expect(call['endedAtSecs'], 300);
      expect(call['isFinal'], isTrue);
      expect(File(storedPath).existsSync(), isFalse);
    });

    test('auto-retries transient 503 recording uploads without alerting before succeeding', () async {
      MediaUploadService.transientRetryBaseDelay =
          const Duration(milliseconds: 15);
      addTearDown(
        () => MediaUploadService.transientRetryBaseDelay =
            const Duration(seconds: 3),
      );

      final fakeRecording = FakeRecordingService();
      Get.put<RecordingService>(fakeRecording);

      final m4a = createSourceFile('retry_503.m4a');
      final entry = await uploads.enqueueUpload(
        filePath: m4a.path,
        filename: 'retry_503.m4a',
        folder: 'recordings',
        durationSecs: 140,
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        atomId: 'atom-503',
        recordingId: 'rec-503',
      );
      uploads.debugFollowUpOverride = (_, assetId) async => 'atom-503';

      final firstTask = fakeTransport.enqueued.single;
      fakeTransport.emitStatus(
        firstTask,
        TaskStatus.failed,
        responseStatusCode: 503,
      );

      await waitFor(() => fakeTransport.enqueued.length == 2);
      expect(
        uploads.entries[entry.taskId]!.state,
        MediaUploadConstants.stateQueued,
      );
      expect(fakeRecording.uploadFailedCalls, isEmpty);
      expect(fakeRecording.reprocessCalls, isEmpty);

      fakeTransport.emitStatus(
        fakeTransport.enqueued[1],
        TaskStatus.complete,
        responseBody: '{"status":{"code":200},"data":{"id":"ast_503_ok"}}',
      );
      await waitFor(() => uploads.entries[entry.taskId]!.isDone);
      expect(uploads.entries[entry.taskId]!.assetId, 'ast_503_ok');
      expect(fakeRecording.uploadFailedCalls, isEmpty);
    });

    test('exhausted transient retries report terminal false with direct error detail and skip reprocess', () async {
      MediaUploadService.transientRetryBaseDelay =
          const Duration(milliseconds: 10);
      addTearDown(
        () => MediaUploadService.transientRetryBaseDelay =
            const Duration(seconds: 3),
      );

      final fakeRecording = FakeRecordingService();
      Get.put<RecordingService>(fakeRecording);

      final failingDirect = _FailingDirectUploadService(
        error: 'S3 PUT rejected checksum',
        statusCode: 503,
      );
      final retryService = MediaUploadService(
        transport: fakeTransport,
        directUploadService: failingDirect,
        directUploadThresholdBytes: 5,
      )..onInit();
      await retryService.initializeUploader();
      addTearDown(retryService.onClose);

      final m4a = createSourceFile('exhaust_503.m4a');
      final entry = await retryService.enqueueUpload(
        filePath: m4a.path,
        filename: 'exhaust_503.m4a',
        folder: 'recordings',
        durationSecs: 240,
        followUpType: MediaUploadConstants.followUpAttachToAtom,
        atomId: 'atom-ex-503',
        recordingId: 'rec-ex-503',
      );

      await waitFor(
        () => (retryService.entries[entry.taskId]?.isFailed ?? false),
      );
      await waitFor(() => fakeRecording.uploadFailedCalls.isNotEmpty);

      final failed = retryService.entries[entry.taskId]!;
      expect(failed.terminalFailure, isFalse);
      expect(failed.statusCode, 503);
      expect(fakeRecording.uploadFailedCalls.single['terminal'], isFalse);
      expect(
        fakeRecording.uploadFailedCalls.single['reason'],
        contains('S3 PUT rejected checksum'),
      );
      expect(fakeRecording.reprocessCalls, isEmpty);
    });
  });
}

class _FailingDirectUploadService extends DirectUploadService {
  _FailingDirectUploadService({
    required this.error,
    required this.statusCode,
  }) : super(api: _DummyApi());

  final String error;
  final int statusCode;

  @override
  Future<DirectUploadResult> uploadFile({
    required String filePath,
    String? filename,
    String? type,
    String? title,
    String? description,
    String? assetableType,
    String? assetableId,
    int? durationSecs,
    String? contentType,
    void Function(double progress)? onProgress,
    bool Function()? isCanceled,
  }) async {
    return DirectUploadResult(error: error, statusCode: statusCode);
  }
}

class _DummyApi extends Fake implements ApiService {}
