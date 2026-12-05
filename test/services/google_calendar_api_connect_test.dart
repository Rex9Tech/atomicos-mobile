// test/services/google_calendar_api_connect_test.dart
//
// The server-side Google Calendar connect flow: with credentials configured
// on the core, “Connect” opens Google's consent in the browser (the real
// Google account — works even without a device-synced Google calendar);
// without credentials it falls back to the legacy device flow.
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/models/api_response.model.dart';
import 'package:atomicos_mobile/services/device_calendar.service.dart';
import 'package:atomicos_mobile/services/google_calendar.service.dart';
import 'package:atomicos_mobile/services/google_calendar_api.service.dart';
import 'package:atomicos_mobile/services/meeting_reminder.service.dart';
import 'package:atomicos_mobile/services/push_notification.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../mocks/test_services.dart';

class FakeGoogleCalendarApi extends GoogleCalendarApiService {
  FakeGoogleCalendarApi({Map<String, dynamic>? payload})
    : payload = payload ?? const <String, dynamic>{};

  final Map<String, dynamic> payload;
  bool disconnected = false;
  int authorizeCalls = 0;

  @override
  Future<ApiResponse<Map<String, dynamic>>> status() async {
    return ApiResponse<Map<String, dynamic>>.success(
      message: 'ok',
      statusCode: 200,
      data: Map<String, dynamic>.from(payload),
    );
  }

  @override
  Future<ApiResponse<String>> authorizeUrl() async {
    authorizeCalls += 1;
    return ApiResponse<String>.success(
      message: 'ok',
      statusCode: 200,
      data:
          'https://accounts.google.com/o/oauth2/v2/auth?client_id=fake'
          '&redirect_uri=https%3A%2F%2Fcore.atomicos.io%2Fintegrations'
          '%2Fgoogle_calendar%2Fcallback',
    );
  }

  @override
  Future<ApiResponse<bool>> disconnectServer() async {
    disconnected = true;
    return ApiResponse<bool>.success(message: 'ok', statusCode: 200, data: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeStorageService storage;
  late FakeGoogleCalendarApi fakeApi;
  late GoogleCalendarService service;
  final launched = <Uri>[];

  void buildService({required Map<String, dynamic> payload}) {
    storage = FakeStorageService();
    Get.put<StorageService>(storage);

    final device = DeviceCalendarService();
    device.debugSupportedOverride = true;
    Get.put<DeviceCalendarService>(device);

    Get.put<PushNotificationService>(FakePushNotificationService());
    Get.put<MeetingReminderService>(MeetingReminderService());

    fakeApi = FakeGoogleCalendarApi(payload: payload);
    service = GoogleCalendarService();
    service.debugSupportedOverride = true;
    service.debugPlatformOverride = 'ios';
    service.debugApiService = fakeApi;
    service.debugLaunchUrl = (uri) async {
      launched.add(uri);
      return true;
    };
    service.debugCanLaunchUrl = (uri) async {
      launched.add(uri);
      return true;
    };
    Get.put<GoogleCalendarService>(service);
    launched.clear();
  }

  setUp(() {
    Get.testMode = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceCalendarChannel, (call) async {
      switch (call.method) {
        case 'hasPermissions':
        case 'requestPermissions':
          return true;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceCalendarChannel, null);
    Get.reset();
  });

  test('configured server → connect opens the Google consent in the browser',
      () async {
    buildService(
      payload: const {'connected': false, 'configured': true, 'email': null},
    );

    final result = await service.connect();

    expect(result, GoogleCalendarConnectResult.browserOpened);
    expect(fakeApi.authorizeCalls, 1);
    expect(launched.single.toString(), contains('accounts.google.com'));
    // The server connection is not recorded until the browser returns.
    expect(service.serverConnected.value, false);
    expect(storage.getGoogleCalendarConnected(), false);
  });

  test('not configured → falls back to the device flow', () async {
    buildService(
      payload: const {'connected': false, 'configured': false, 'email': null},
    );
    service.debugAndroidCanResolve = (_) async => true;
    service.debugPlatformOverride = 'android';
    service.debugAndroidLaunch = (_) async => true;

    final result = await service.connect();

    expect(result, GoogleCalendarConnectResult.connected);
    expect(fakeApi.authorizeCalls, 0);
    expect(storage.getGoogleCalendarConnected(), true);
  });

  test('syncServerStatus mirrors connected + email into the service', () async {
    buildService(
      payload: const {
        'connected': true,
        'configured': true,
        'email': 'owner@atomicos.io',
      },
    );

    await service.syncServerStatus();

    expect(service.serverConnected.value, true);
    expect(service.serverEmail.value, 'owner@atomicos.io');
    expect(service.connected.value, true);
    expect(storage.getGoogleCalendarConnected(), true);
  });

  test('disconnect revokes the server connection and clears the flags',
      () async {
    buildService(
      payload: const {
        'connected': true,
        'configured': true,
        'email': 'owner@atomicos.io',
      },
    );
    await service.syncServerStatus();

    await service.disconnect();

    expect(fakeApi.disconnected, true);
    expect(service.serverConnected.value, false);
    expect(service.serverEmail.value, isEmpty);
    expect(service.connected.value, false);
    expect(storage.getGoogleCalendarConnected(), false);
  });
}
