// test/services/speech_service_test.dart
import 'dart:math' as math;
import 'dart:typed_data';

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

  @override
  Future<bool> subscribe(
    String channel, {
    Map<String, dynamic>? params,
  }) async {
    subscribeCalls++;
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
  ]) {}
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
      expect(ESpeechListenResult.values.length, greaterThanOrEqualTo(5));
      expect(ESpeechListenResult.started, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.alreadyListening, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.disconnected, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.permissionDenied, isA<ESpeechListenResult>());
      expect(ESpeechListenResult.failed, isA<ESpeechListenResult>());
    });
  });

  group('SpeechService stale-caption watchdog', () {
    late _TrackingSocketService socket;
    late SpeechService speech;

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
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
      Get.reset();
    });

    test('re-attaches dropped caption channel and recovers stale streams without stopping mic', () async {
      speech.allowBackgroundListening = true;
      speech.isListening.value = true;

      // 1. Watchdog notices unsubscribed caption channel and re-attaches.
      await speech.runWatchdogCheck();
      expect(socket.subscribeCalls, 1);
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
}
