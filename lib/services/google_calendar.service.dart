// lib/services/google_calendar.service.dart
import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import 'device_calendar.service.dart';
import 'google_calendar_api.service.dart';
import 'meeting_reminder.service.dart';
import 'storage.service.dart';

/// The Google Calendar app on Android (Play Store listing id).
const String googleCalendarAndroidPackage = 'com.google.android.calendar';

/// The URL scheme the Google Calendar iOS app registers.
const String googleCalendarIosUrlScheme = 'googlecalendar://';

const String googleCalendarPlayStoreUrl =
    'https://play.google.com/store/apps/details?id=com.google.android.calendar';

const String googleCalendarAppStoreUrl =
    'https://apps.apple.com/app/id909319292';

/// Outcome of the “Connect Google Calendar” action.
enum GoogleCalendarConnectResult {
  /// The app is present, calendar access granted, meetings fetched.
  connected,

  /// Consent opened in the browser — the connection completes when the
  /// browser bounces back to the app (“browserOpened” is not an error).
  browserOpened,

  /// The app is not installed — the visitor was sent to the store.
  storeOpened,

  /// Calendar access was refused.
  permissionDenied,

  /// Not running on a supported platform.
  unsupported,

  /// Something failed along the way.
  failed,
}

typedef GoogleCalendarUrlCheck = Future<bool> Function(Uri uri);
typedef GoogleCalendarUrlLaunch = Future<bool> Function(Uri uri);
typedef GoogleCalendarPackageCheck = Future<bool> Function(String package);
typedef GoogleCalendarPackageLaunch = Future<bool> Function(String package);

/// Bridges AtomicOS to Google Calendar.
///
/// Preferred path (both platforms): the **server-side Google connection**
/// ([GoogleCalendarApiService]) — “Connect” opens Google's consent in the
/// browser and the core reads/creates events through the Calendar API, so a
/// real Google account is connected even when the device calendar has none
/// synced (e.g. iOS without a Google account in Settings).
///
/// Fallback path (server credentials absent): the legacy device flow — the
/// Google Calendar app presence check, the store hand-off when missing, and
/// the on-device calendar read that arms meeting reminders.
class GoogleCalendarService extends GetxService {
  late final StorageService _storage;
  late final DeviceCalendarService _deviceCalendar;
  late final MeetingReminderService _reminders;

  /// Test override for the server-side connection service.
  @visibleForTesting
  GoogleCalendarApiService? debugApiService;

  GoogleCalendarApiService? get _apiService =>
      debugApiService ??
      (Get.isRegistered<GoogleCalendarApiService>()
          ? Get.find<GoogleCalendarApiService>()
          : null);

  /// Reactive mirror of the SERVER-side connection (real Google account).
  final serverConnected = false.obs;

  /// The email of the server-connected Google account (empty until known).
  final serverEmail = ''.obs;

  /// Platform gate — tests flip this on.
  @visibleForTesting
  bool debugSupportedOverride = false;

  /// Platform override for tests: 'android' or 'ios'.
  @visibleForTesting
  String? debugPlatformOverride;

  @visibleForTesting
  GoogleCalendarUrlCheck? debugCanLaunchUrl;

  @visibleForTesting
  GoogleCalendarUrlLaunch? debugLaunchUrl;

  @visibleForTesting
  GoogleCalendarPackageCheck? debugAndroidCanResolve;

  @visibleForTesting
  GoogleCalendarPackageLaunch? debugAndroidLaunch;

  bool get _isAndroid => debugPlatformOverride != null
      ? debugPlatformOverride == 'android'
      : Platform.isAndroid;

  bool get _isIOS =>
      debugPlatformOverride != null ? debugPlatformOverride == 'ios' : Platform.isIOS;

  bool get _supported =>
      debugSupportedOverride || Platform.isAndroid || Platform.isIOS;

  @override
  void onInit() {
    super.onInit();
    _storage = Get.find<StorageService>();
    _deviceCalendar = Get.find<DeviceCalendarService>();
    _reminders = Get.find<MeetingReminderService>();
    connected.value = _storage.getGoogleCalendarConnected();
  }

  /// Whether the user connected Google Calendar (persisted flag).
  bool get isConnected => _storage.getGoogleCalendarConnected();

  /// Reactive mirror of [isConnected] — the Settings status UI observes it.
  final connected = false.obs;

  /// Pulls the server-side connection state into [serverConnected] /
  /// [serverEmail] (and folds it into [connected]). Silent on failure.
  Future<void> syncServerStatus() async {
    final api = _apiService;
    if (api == null) return;
    final res = await api.refreshStatus();
    if (!res.success) return;
    serverConnected.value = api.connected.value;
    serverEmail.value = api.email.value;
    if (serverConnected.value) {
      _storage.setGoogleCalendarConnected(true);
      connected.value = true;
      await _reminders.ensureLiveSync();
    } else if (api.configured.value) {
      // Server is configured for Google OAuth and explicitly reports not
      // connected (revoked, expired, or never connected) — keep local state
      // in sync so Settings/Home/Agenda never disagree.
      _storage.setGoogleCalendarConnected(false);
      connected.value = false;
    }
  }

  /// Is the Google Calendar app installed on this device?
  Future<bool> isInstalled() async {
    if (!_supported) return false;
    if (_isAndroid) return _androidCanResolve(googleCalendarAndroidPackage);
    return _canLaunchUrl(Uri.parse(googleCalendarIosUrlScheme));
  }

  /// Opens the Google Calendar app (no-op when it is not installed).
  Future<bool> openApp() async {
    if (!_supported) return false;
    if (_isAndroid) return _androidLaunch(googleCalendarAndroidPackage);
    return _launchUrl(Uri.parse(googleCalendarIosUrlScheme));
  }

  /// The store page for this platform (null off-platform).
  Uri? storeUrl() {
    if (_isAndroid) return Uri.parse(googleCalendarPlayStoreUrl);
    if (_isIOS) return Uri.parse(googleCalendarAppStoreUrl);
    return null;
  }

  /// Opens this platform's store page for Google Calendar.
  Future<bool> openStore() async {
    final url = storeUrl();
    if (!_supported || url == null) return false;
    return _launchUrl(url);
  }

  /// The popup's “Connect” action:
  /// - server connection available → open Google's consent in the browser;
  /// - otherwise the legacy flow: no Google Calendar app → route to the
  ///   store; app present → request calendar access, fetch the upcoming
  ///   meetings and arm the meeting reminders.
  Future<GoogleCalendarConnectResult> connect() async {
    if (!_supported) return GoogleCalendarConnectResult.unsupported;

    // Preferred: the real Google connection via the server. “Configured”
    // can be false in dev/test envs — then the device flow below applies.
    final api = _apiService;
    if (api != null) {
      if (!api.configured.value) {
        await syncServerStatus();
      }
      if (api.configured.value) {
        final result = await api.authorizeUrl();
        final url = result.data;
        if (result.success && url != null && url.isNotEmpty) {
          final opened = await _launchUrl(Uri.parse(url));
          return opened
              ? GoogleCalendarConnectResult.browserOpened
              : GoogleCalendarConnectResult.failed;
        }
      }
    }

    if (!await isInstalled()) {
      return await openStore()
          ? GoogleCalendarConnectResult.storeOpened
          : GoogleCalendarConnectResult.failed;
    }

    // Native read bridges exist on Android (CalendarContract) and iOS
    // (EventKit) — on other platforms the connection is recorded and the
    // reminder pass is a no-op.
    if (_deviceCalendar.isSupported &&
        !await _deviceCalendar.ensurePermissions()) {
      return GoogleCalendarConnectResult.permissionDenied;
    }

    _storage.setGoogleCalendarConnected(true);
    connected.value = true;
    await _reminders.refresh();
    await _reminders.ensureLiveSync();
    return GoogleCalendarConnectResult.connected;
  }

  /// Forgets the connection and cancels every armed reminder. Revokes the
  /// server-side Google grant too when one exists.
  Future<void> disconnect() async {
    final api = _apiService;
    if (api != null &&
        (serverConnected.value || api.connected.value || api.configured.value)) {
      await api.disconnectServer();
      serverConnected.value = false;
      serverEmail.value = '';
    }
    _storage.setGoogleCalendarConnected(false);
    connected.value = false;
    await _reminders.cancelAll();
  }

  // ===== platform hooks (overridden in tests) =====

  Future<bool> _canLaunchUrl(Uri uri) =>
      debugCanLaunchUrl?.call(uri) ?? canLaunchUrl(uri);

  Future<bool> _launchUrl(Uri uri) =>
      debugLaunchUrl?.call(uri) ??
      launchUrl(uri, mode: LaunchMode.externalApplication);

  Future<bool> _androidCanResolve(String package) async {
    final override = debugAndroidCanResolve;
    if (override != null) return override(package);
    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        category: 'android.intent.category.LAUNCHER',
        package: package,
      );
      return (await intent.canResolveActivity()) ?? false;
    } catch (error) {
      debugPrint('🗓️ [GoogleCalendar] resolve failed: $error');
      return false;
    }
  }

  Future<bool> _androidLaunch(String package) async {
    final override = debugAndroidLaunch;
    if (override != null) return override(package);
    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        category: 'android.intent.category.LAUNCHER',
        package: package,
      );
      await intent.launch();
      return true;
    } catch (error) {
      debugPrint('🗓️ [GoogleCalendar] launch failed: $error');
      return false;
    }
  }
}
