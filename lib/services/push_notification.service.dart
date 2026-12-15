// lib/services/push_notification.service.dart

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:live_activities/live_activities.dart';
import 'package:live_activities/models/url_scheme_data.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/modules/ai/ai.dart';
import 'package:atomicos_mobile/modules/atom_details/atom_details.dart';
import 'package:atomicos_mobile/routes/routes.dart';
import 'package:atomicos_mobile/services/analytics.service.dart';
import 'package:atomicos_mobile/services/meeting_reminder.service.dart';
import 'package:atomicos_mobile/services/socket.service.dart';

/// App-level notification stack: OneSignal (remote), local notifications, Live Activities.
class PushNotificationService extends GetxService {
  late final AnalyticsService _analytics = Get.find<AnalyticsService>();
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  LiveActivities? _liveActivities;
  bool _localNotificationsReady = false;

  /// Headless sync-isolate mode (see `background_calendar_sync.dart`): skips
  /// OneSignal and listener setup - only local notifications are used there.
  static bool backgroundMode = false;

  bool get isLocalNotificationsReady => _localNotificationsReady;

  /// Live Activity deep-link stream (Pause/Resume). Null when unavailable.
  Stream<UrlSchemeData>? liveActivityUrlSchemeStream() {
    final plugin = _liveActivities;
    if (plugin == null) return null;
    return plugin.urlSchemeStream();
  }

  @override
  void onInit() {
    super.onInit();
    if (backgroundMode) return;
    _initOneSignal();
    _setupListeners();
  }

  /// Local notifications + Live Activities - call once from app startup.
  Future<void> initializePlatform() async {
    await _initializeLocalNotifications();
    await _initializeLiveActivities();
  }

  /// Local notifications only - used by the headless background sync isolate
  /// (no Live Activities, no OneSignal there).
  Future<void> initializeLocalOnly() => _initializeLocalNotifications();

  void _initOneSignal() {
    try {
      final appId = AppConfig.oneSignalAppId;
      if (appId.isNotEmpty && appId != 'one signal app id not found') {
        OneSignal.Debug.setLogLevel(
          kDebugMode ? OSLogLevel.verbose : OSLogLevel.none,
        );
        OneSignal.initialize(appId);
        debugPrint('✅ OneSignal initialized');
      } else {
        debugPrint('⚠️ OneSignal skipped: no app ID configured');
      }
    } catch (e) {
      debugPrint('❌ OneSignal init failed: $e');
    }
  }

  @visibleForTesting
  bool shouldDisplayForegroundNotification(Map<String, dynamic>? data) {
    final type = data?[NotificationKeys.type]?.toString() ?? '';
    final opStatus =
        data?[NotificationKeys.operationStatus]?.toString().toLowerCase() ?? '';

    if (type == NotificationConstants.aiResponseReady &&
        (opStatus == NotificationConstants.statusQueued ||
            opStatus == NotificationConstants.statusProcessing)) {
      return false;
    }

    final isSocketConnected =
        Get.isRegistered<SocketService>() &&
        Get.find<SocketService>().isConnected.value;

    if (type == NotificationConstants.aiResponseReady ||
        type == NotificationConstants.aiResponseFailed) {
      if (isSocketConnected) return false;
      final ai = AiController.active;
      if (Get.currentRoute == AppRoutes.ai && ai != null) {
        final roomId = data?[AiKeys.roomId]?.toString() ?? '';
        if (roomId.isEmpty || roomId == ai.currentRoomId.value) {
          return false;
        }
      }
      return true;
    }

    if (type == EWsEventType.atomUpdated.value ||
        type == EWsEventType.assetProcessed.value ||
        type == EWsEventType.recordingCompleted.value) {
      if (isSocketConnected) return false;
      final details = AtomDetailsController.active;
      if (Get.currentRoute == AppRoutes.atomDetail && details != null) {
        final atomId = data?[AtomKeys.atomId]?.toString() ?? '';
        if (atomId.isNotEmpty && atomId == details.atomId.value) {
          return false;
        }
      }
      return true;
    }

    if (type == NotificationConstants.meetingReminder) {
      final startAtIso = data?[AtomKeys.startAt]?.toString() ?? '';
      final title = data?[NotificationKeys.title]?.toString() ?? '';
      final startUtc = DateTime.tryParse(startAtIso)?.toUtc();
      final alreadyPast =
          startUtc != null && !startUtc.isAfter(DateTime.now().toUtc());
      final alreadyTriggeredOffline =
          Get.isRegistered<MeetingReminderService>() &&
          Get.find<MeetingReminderService>().wasTriggeredOffline(
            title: title,
            startAtIso: startAtIso,
          );
      if (alreadyPast || alreadyTriggeredOffline) {
        return false;
      }
    }

    return true;
  }

  void _setupListeners() {
    try {
      OneSignal.Notifications.addForegroundWillDisplayListener((event) {
        if (!shouldDisplayForegroundNotification(
          event.notification.additionalData,
        )) {
          event.preventDefault();
          return;
        }
        event.notification.display();
      });

      OneSignal.Notifications.addClickListener((event) {
        final data = event.notification.additionalData;
        final notificationId = data?[AnalyticsConstants.paramNotificationId]
            ?.toString();
        if (notificationId != null && notificationId.isNotEmpty) {
          _analytics.logOpenNotification(notificationId);
        }

        final link = data?[NotificationKeys.link]?.toString();
        final type = data?[NotificationKeys.type]?.toString();

        if (link != null && link.isNotEmpty &&
            type != NotificationConstants.signInAlert) {
          AppRoutes.handleDeepLink(link);
        }
      });
    } catch (e) {
      debugPrint('❌ OneSignal listener setup failed: $e');
    }
  }

  Future<void> _initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    // Do not auto-prompt on iOS - OneSignal.requestPermission() handles it
    // after auth. Default DarwinInitializationSettings requests alert/badge/sound
    // and caused a duplicate system dialog on first install.
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(settings: settings);
    _localNotificationsReady = true;
    debugPrint('✅ Local notifications initialized');
  }

  Future<void> _initializeLiveActivities() async {
    if (!Platform.isIOS) return;
    try {
      _liveActivities = LiveActivities();
      await _liveActivities!.init(
        appGroupId: NotificationConstants.iosAppGroupId,
        urlScheme: NotificationConstants.iosLiveActivityUrlScheme,
      );
      debugPrint('✅ Live Activities initialized');
    } catch (error) {
      debugPrint('⚠️ Live Activities init skipped: $error');
      _liveActivities = null;
    }
  }

  Future<void> createAndroidChannel(AndroidNotificationChannel channel) async {
    if (!Platform.isAndroid || !_localNotificationsReady) return;
    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(channel);
  }

  Future<void> showLocalNotification({
    required int id,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {
    if (!_localNotificationsReady) return;
    await _localNotifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  /// Schedules a local notification at [when] (device-local time). Exact
  /// alarms are used when the OS permits them, inexact otherwise.
  Future<void> scheduleLocalNotification({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    required NotificationDetails details,
    String? payload,
  }) async {
    if (!_localNotificationsReady) return;
    await _localNotifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(when, tz.UTC),
      notificationDetails: details,
      androidScheduleMode: await _preferredScheduleMode(),
      payload: payload,
    );
  }

  /// Cancels a scheduled (or already shown) local notification.
  Future<void> cancelLocalNotification(int id) async {
    if (!_localNotificationsReady) return;
    await _localNotifications.cancel(id: id);
  }

  Future<AndroidScheduleMode> _preferredScheduleMode() async {
    try {
      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null &&
          (await androidPlugin.canScheduleExactNotifications() ?? false)) {
        return AndroidScheduleMode.exactAllowWhileIdle;
      }
    } catch (error) {
      debugPrint('⚠️ Exact alarm check failed: $error');
    }
    return AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<bool> createLiveActivity(
    String activityId,
    Map<String, dynamic> data,
  ) async {
    if (!Platform.isIOS || _liveActivities == null) return false;
    try {
      // createOrUpdate keeps a stable custom id (assetId) via uuid5 attributes.
      await _liveActivities!.createOrUpdateActivity(
        activityId,
        data,
        iOSEnableRemoteUpdates: false,
      );
      return true;
    } catch (error) {
      debugPrint('⚠️ Live Activity create skipped: $error');
      return false;
    }
  }

  Future<void> updateLiveActivity(
    String activityId,
    Map<String, dynamic> data,
  ) async {
    if (!Platform.isIOS || _liveActivities == null) return;
    try {
      await _liveActivities!.createOrUpdateActivity(
        activityId,
        data,
        iOSEnableRemoteUpdates: false,
      );
    } catch (error) {
      debugPrint('⚠️ Live Activity update skipped: $error');
    }
  }

  Future<void> endLiveActivity(String activityId) async {
    if (!Platform.isIOS || _liveActivities == null) return;
    try {
      await _liveActivities!.endActivity(activityId);
    } catch (error) {
      debugPrint('⚠️ Live Activity end skipped: $error');
    }
  }

  /// The system permission request started this session, if any. Home's
  /// in-app prompt defers to it so the user isn't asked twice.
  Future<void>? get permissionRequest => _permissionRequest;
  Future<void>? _permissionRequest;

  // Request notification permission (call after onboarding/signin)
  Future<void> requestPermission() =>
      _permissionRequest ??= _requestPermission();

  Future<void> _requestPermission() async {
    try {
      await OneSignal.Notifications.requestPermission(true);
      debugPrint('✅ Push permission requested');
    } catch (e) {
      debugPrint('❌ Failed to request push permission: $e');
    }
  }

  // Sync user data with OneSignal (call after auth)
  Future<void> syncUser(UserModel user) async {
    try {
      OneSignal.login(user.id);
      await OneSignal.User.addEmail(user.email);
      // 2 ok, 4 not ok probably max 3 tags for free plan
      OneSignal.User.addTags({'username': user.username ?? ''});
      debugPrint('✅ OneSignal synced for user: ${user.email}');
    } catch (e) {
      debugPrint('❌ Failed to sync OneSignal: $e');
    }
  }

  // Clear user data (call on logout)
  Future<void> clearUser() async {
    try {
      OneSignal.logout();
      debugPrint('✅ OneSignal user cleared');
    } catch (e) {
      debugPrint('❌ Failed to clear OneSignal: $e');
    }
  }
}
