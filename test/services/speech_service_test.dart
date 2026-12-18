// test/services/speech_service_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/services.dart';

import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/api.service.dart';
import 'package:atomicos_mobile/services/permission.service.dart';
import 'package:atomicos_mobile/services/socket.service.dart';
import 'package:atomicos_mobile/services/speech.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import '../mocks/test_services.dart';

class _NoopApiService extends ApiService {
  @override
  void onInit() {}
}

class _TrackingSocketService extends FakeSocketService {
  int subscribeCalls = 0;
  int unsubscribeCalls = 0;
  Map<String, dynamic>? lastSubscribeParams;
  final List<(String, Map<String, dynamic>?)> performedActions = [];

  @override
  Future<bool> subscribe(
    String channel, {
    Map<String, dynamic>? params,
  }) async {
    subscribeCalls++;
    lastSubscribeParams = params;
    return true;
  }

  @override
  void unsubscribe(String channel) {
    unsubscribeCalls++;
  }

  @override
  void perform(
    String channel,
    String action, [
    Map<String, dynamic>? data,
  ]) {
    performedActions.add((action, data));
  }
}

Uint8List _audibleTone({int durationMs = 1000}) {
  const sampleRate = AppConstants.speechSampleRate;
  final sampleCount = (sampleRate * durationMs) ~/ 1000;
  final out = Uint8List(sampleCount * 2);
  for (var i = 0; i < sampleCount; i++) {
    final theta = 2.0 * math.pi * 440.0 * i / sampleRate;
    final sample = (1200.0 * math.sin(theta)).round().clamp(-32768, 32767);
    out[i * 2] = sample & 0xFF;
    out[i * 2 + 1] = (sample >> 8) & 0xFF;
  }
  return out;
}

void main() {
  group('Speech Constants & Routes', () {
    test('SpeechKeys defines all necessary keys', () {
      expect(SpeechKeys.channel, equals('SpeechLiveChannel'));
      expect(SpeechKeys.sessionId, equals('session_id'));
      expect(SpeechKeys.action, equals('action'));
      expect(SpeechKeys.audio, equals('audio'));
      expect(SpeechKeys.ttsMediaId, equals('tts'));
      expect(SpeechKeys.audioUrl, equals('audio_url'));
      expect(SpeechKeys.text, equals('text'));
      expect(SpeechKeys.voiceName, equals('voice_name'));
      expect(SpeechKeys.messageId, equals('message_id'));
      expect(SpeechKeys.roomId, equals('room_id'));
      expect(SpeechKeys.jobId, equals('job_id'));
      expect(SpeechKeys.status, equals('status'));
      expect(SpeechKeys.chunk, equals('chunk'));
      expect(SpeechKeys.stop, equals('stop'));
      expect(SpeechKeys.cancel, equals('cancel'));
      expect(SpeechKeys.partial, equals('partial'));
      expect(SpeechKeys.finalPhrase, equals('final'));
      expect(SpeechKeys.error, equals('error'));
    });

    test('ServerRoutes includes correct speech endpoints', () {
      expect(ServerRoutes.textToSpeech, equals('/v1/speech/tts'));
      expect(ServerRoutes.speechToText, equals('/v1/speech/stt'));
    });

    test('ESpeechEventType enums map correctly', () {
      expect(ESpeechEventType.values.length, greaterThanOrEqualTo(4));
      expect(ESpeechEventType.partial, isA<ESpeechEventType>());
      expect(ESpeechEventType.finalPhrase, isA<ESpeechEventType>());
      expect(ESpeechEventType.error, isA<ESpeechEventType>());
      expect(ESpeechEventType.unknown, isA<ESpeechEventType>());
    });

    test('ESpeechListenResult enum values exist', () {
      expect(ESpeechListenResult.values.length, greaterThanOrEqualTo(6));
      expect(ESpeechListenResult.started, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.alreadyListening, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.disconnected, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.permissionDenied, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.failed, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.cancelled, isA<ESpeechListenResult>());
    });
  });

  group('SpeechService stale-caption watchdog', () {
    late _TrackingSocketService socket;
    late SpeechService speech;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'),
            (call) async => null,
          );
      Get.testMode = true;
      Get.reset();
      socket = _TrackingSocketService();
      socket.isConnected.value = true;
      Get.put<ApiService>(_NoopApiService());
      Get.put<SocketService>(socket);
      Get.put<PermissionService>(FakePermissionService());
      Get.put<StorageService>(FakeStorageService());
      speech = SpeechService()..onInit();
    });

    tearDown(() async {
      await speech.stopListening();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'),
            null,
          );
      Get.reset();
    });

    test('re-attaches dropped caption channel and recovers stale streams without stopping mic', () async {
      speech.allowBackgroundListening = true;
      speech.isListening.value = true;

      // 1. Watchdog notices unsubscribed caption channel and re-attaches.
      await speech.runWatchdogCheck();
      expect(socket.subscribeCalls, 1);
      expect(socket.lastSubscribeParams?[SpeechKeys.sessionId], isNotEmpty);
      expect(speech.isReconnectingCaptions.value, isFalse);

      // 2. Feed 36s of audible classroom speech with no caption events arriving.
      final chunk = _audibleTone(durationMs: 1000);
      for (var i = 0; i < 36; i++) {
        speech.processAudioChunkForTest(chunk);
      }

      // 3. Watchdog detects stale captions after threshold and rotates subscription
      // while leaving the microphone session alive.
      await speech.runWatchdogCheck(
        now: DateTime.now().add(const Duration(seconds: 40)),
      );
      expect(socket.unsubscribeCalls, 1);
      expect(speech.isReconnectingCaptions.value, isTrue);
      expect(speech.isListening.value, isTrue);
    });

    test('does not rotate healthy stream when partial/final captions arrive', () async {
      speech.allowBackgroundListening = true;
      speech.isListening.value = true;
      await speech.runWatchdogCheck();

      final chunk = _audibleTone(durationMs: 1000);
      for (var i = 0; i < 36; i++) {
        speech.processAudioChunkForTest(chunk);
      }

      speech.onSpeechEvent(
        SocketMessage(
          channel: SpeechKeys.channel,
          type: SpeechKeys.partial,
          message: 'Welcome everyone to class today',
        ),
        ESpeechEventType.partial,
      );

      await speech.runWatchdogCheck(
        now: DateTime.now().add(const Duration(seconds: 40)),
      );
      expect(socket.unsubscribeCalls, 0);
      expect(speech.isReconnectingCaptions.value, isFalse);
    });
  });

  group('SpeechService instant stopListening and cancelListening', () {
    late _TrackingSocketService socket;
    late SpeechService speech;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'),
            (call) async => null,
          );
      Get.testMode = true;
      Get.reset();
      socket = _TrackingSocketService();
      socket.isConnected.value = true;
      Get.put<ApiService>(_NoopApiService());
      Get.put<SocketService>(socket);
      Get.put<PermissionService>(FakePermissionService());
      Get.put<StorageService>(FakeStorageService());
      speech = SpeechService()..onInit();
    });

    tearDown(() async {
      await speech.cancelListening();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'),
            null,
          );
      Get.reset();
    });

    test('stopListening(finalPhraseGrace: Duration.zero) flips state synchronously and promotes pending partial', () async {
      speech.allowBackgroundListening = true;
      speech.isListening.value = true;
      await speech.runWatchdogCheck();
      speech.onSpeechEvent(
        SocketMessage(
          channel: SpeechKeys.channel,
          type: SpeechKeys.partial,
          message: 'Quick status update',
        ),
        ESpeechEventType.partial,
      );

      final stopFuture = speech.stopListening(finalPhraseGrace: Duration.zero);

      expect(speech.isListening.value, isFalse);
      expect(speech.isListenSessionActive, isFalse);
      expect(speech.liveText.value, 'Quick status update');
      expect(socket.unsubscribeCalls, 1);
      expect(socket.performedActions.map((e) => e.$1), contains(SpeechKeys.cancel));

      await stopFuture;
    });

    test('stopListening() with default grace sends stop so live meetings flush the closing phrase', () async {
      speech.allowBackgroundListening = true;
      speech.isListening.value = true;
      await speech.runWatchdogCheck();

      final stopFuture = speech.stopListening();

      expect(speech.isListening.value, isFalse);
      await stopFuture;
      expect(socket.unsubscribeCalls, 1);
      expect(socket.performedActions.map((e) => e.$1), contains(SpeechKeys.stop));
    });

    test('cancelListening flips state synchronously, discards partial, and ignores late socket events', () async {
      speech.allowBackgroundListening = true;
      speech.isListening.value = true;
      await speech.runWatchdogCheck();
      speech.onSpeechEvent(
        SocketMessage(
          channel: SpeechKeys.channel,
          type: SpeechKeys.finalPhrase,
          message: 'Initial seed.',
        ),
        ESpeechEventType.finalPhrase,
      );
      speech.onSpeechEvent(
        SocketMessage(
          channel: SpeechKeys.channel,
          type: SpeechKeys.partial,
          message: 'unfinished partial',
        ),
        ESpeechEventType.partial,
      );

      final cancelFuture = speech.cancelListening();

      expect(speech.isListening.value, isFalse);
      expect(speech.isListenSessionActive, isFalse);
      expect(socket.unsubscribeCalls, 1);
      expect(socket.performedActions.map((e) => e.$1), contains(SpeechKeys.cancel));

      speech.onSpeechEvent(
        SocketMessage(
          channel: SpeechKeys.channel,
          type: SpeechKeys.finalPhrase,
          message: 'Late final event',
        ),
        ESpeechEventType.finalPhrase,
      );
      expect(speech.liveText.value, 'Initial seed. unfinished partial');

      await cancelFuture;
    });
  });

  test('SpeechService.repairWavHeaderIfNeeded repairs crashed WAV headers whose size fields stayed zero', () async {
      final tmp = Directory.systemTemp.createTempSync('wav_repair_test');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final wav = File('${tmp.path}/crashed.wav');
      final data = List<int>.filled(640, 7);
      final header = <int>[
        ...'RIFF'.codeUnits, 0, 0, 0, 0,
        ...'WAVE'.codeUnits,
        ...'fmt '.codeUnits, 16, 0, 0, 0, 1, 0, 1, 0, 0x80, 0x3E, 0, 0, 0, 0x7D, 0, 0, 2, 0, 16, 0,
        ...'data'.codeUnits, 0, 0, 0, 0,
      ];
      wav.writeAsBytesSync([...header, ...data]);

      final repaired = await SpeechService.repairWavHeaderIfNeeded(wav.path);
      expect(repaired, isTrue);

      final bytes = wav.readAsBytesSync();
      final riffSize =
          bytes[4] | (bytes[5] << 8) | (bytes[6] << 16) | (bytes[7] << 24);
      final dataSize =
          bytes[40] | (bytes[41] << 8) | (bytes[42] << 16) | (bytes[43] << 24);
      expect(dataSize, 640);
      expect(riffSize, 640 + 36);
    });
}
