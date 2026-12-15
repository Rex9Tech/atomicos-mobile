// test/modules/live_activity/live_activity_page_reactivity_test.dart
//
// Regression test for LiveActivityPage reactive updates:
// Moving Obx inside Builder ensures elapsedSeconds, captionsVisible,
// isTranscriptLive, and transcript text rebuild the UI immediately during
// recording without waiting for isFinishing to flip on End.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/locales.dart';
import 'package:atomicos_mobile/modules/ai/services/recording.service.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';
import 'package:atomicos_mobile/modules/live_activity/live_activity.dart';
import 'package:atomicos_mobile/services/media.service.dart';
import 'package:atomicos_mobile/services/recording_session.service.dart';
import 'package:atomicos_mobile/services/socket.service.dart';
import 'package:atomicos_mobile/services/speech.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../../mocks/test_services.dart';

class _TestPathProvider extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  _TestPathProvider(this.root);
  final String root;

  @override
  Future<String?> getApplicationSupportPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => '$root/tmp';
}

class _FakeRecordingSessionService extends RecordingSessionService {
  @override
  Future<void> start({required String title}) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> markRunning(String elapsed) async {}

  @override
  Future<void> markPaused(String elapsed) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempRoot;

  setUp(() {
    Get.testMode = true;
    tempRoot = Directory.systemTemp.createTempSync('live_activity_page_test_');
    PathProviderPlatform.instance = _TestPathProvider(tempRoot.path);

    Get.put<StorageService>(FakeStorageService());
    Get.put<RecordingService>(FakeRecordingService());
    Get.put<MediaService>(FakeMediaService());
    Get.put<HomeService>(FakeHomeService());
    Get.put<SpeechService>(FakeSpeechService());
    Get.put<SocketService>(FakeSocketService());
    Get.put<RecordingSessionService>(_FakeRecordingSessionService());
  });

  tearDown(() {
    Get.reset();
    if (tempRoot.existsSync()) {
      tempRoot.deleteSync(recursive: true);
    }
  });

  testWidgets('updates timer and live captions immediately during recording', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375 * 3, 812 * 3);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (context, child) => GetMaterialApp(
          theme: Design.theme.light,
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          home: const LiveActivityPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Dismiss the initial recording-language sheet so startRecording proceeds.
    if (find.text('English').evaluate().isNotEmpty) {
      await tester.tap(find.text('English'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    expect(find.text(AppLocales.recording.captionsTurnOn.tr), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);

    // Advance the periodic 1s timer by 3 seconds and verify the UI updates
    // live without ending the meeting.
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:03'), findsOneWidget);

    // Enable live captions via the CTA button and verify the UI switches to
    // the transcript panel immediately.
    await tester.tap(find.text(AppLocales.recording.captionsTurnOn.tr));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text(AppLocales.recording.captionsTurnOn.tr), findsNothing);
    expect(find.text(AppLocales.recording.badgeLive.tr), findsOneWidget);

    // Dispose the page cleanly so its periodic timer cancels before teardown.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
