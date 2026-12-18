// lib/services/meeting_reminder.service.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import 'package:atomicos_mobile/helpers/date_time.helper.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/agenda/controllers/agenda.controller.dart';
import 'package:atomicos_mobile/modules/home/controllers/home.controller.dart';

import 'device_calendar.service.dart';
import 'push_notification.service.dart';
import 'storage.service.dart';

/// Arms local device-calendar notifications ahead of timed calendar meetings.
///
/// Reads upcoming meetings directly from the device's native calendar provider
/// (Android CalendarContract / iOS EventKit) whenever calendar permissions are
/// granted and `alertsEnabled` is true in user settings.
class MeetingReminderService extends GetxService with WidgetsBindingObserver {
  late final StorageService _storage;
  late final DeviceCalendarService _deviceCalendar;
  late final PushNotificationService _push;

  /// How early a meeting reminder fires - configurable in Settings
  /// ("Meeting alerts", default 30 minutes).
  Duration get leadTime =>
      Duration(minutes: _storage.getMeetingAlertLeadMinutes());

  /// How far ahead meetings are fetched and armed.
  static const Duration horizon = Duration(hours: 48);

  /// Meeting reminder notification ids live in this band so they never clash
  /// with other local notifications (media downloads, etc.).
  static const int notificationIdBase = 72000;

  static const String _channelId = 'atomicos_meetings';

  /// Native calendar-change events (CalendarWatcher on Android) - live sync
  /// while the app process is alive.
  static const MethodChannel _eventsChannel = MethodChannel(
    'atomicos/calendar_events',
  );

  bool _refreshInFlight = false;
  DateTime? _lastNativeRefresh;

  @override
  void onInit() {
    super.onInit();
    _storage = Get.find<StorageService>();
    _deviceCalendar = Get.find<DeviceCalendarService>();
    _push = Get.find<PushNotificationService>();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isAndroid || Platform.isIOS) {
      _eventsChannel.setMethodCallHandler(_onNativeCalendarEvent);
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
    }
  }

  /// Fired by the native calendar observer (debounced ~1 s) whenever the
  /// device calendar changes - re-arm reminders right away.
  Future<dynamic> _onNativeCalendarEvent(MethodCall call) async {
    if (call.method != 'calendarChanged') return null;
    final now = DateTime.now();
    final last = _lastNativeRefresh;
    if (last != null && now.difference(last) < const Duration(seconds: 3)) {
      return null;
    }
    _lastNativeRefresh = now;
    await refresh();
    if (Get.isRegistered<HomeController>()) {
      unawaited(Get.find<HomeController>().refreshUpcomingMeetings());
    }
    final agenda = AgendaController.active ??
        (Get.isRegistered<AgendaController>()
            ? Get.find<AgendaController>()
            : null);
    if (agenda != null && !agenda.isClosed) {
      unawaited(agenda.refreshUpcomingMeetings());
    }
    return null;
  }

  /// Whether meeting alerts are switched on (Settings → Meeting alerts).
  bool get alertsEnabled => _storage.getMeetingAlertsEnabled();

  /// How many reminders are currently armed.
  int get armedCount => _storage.getMeetingReminders().length;

  /// Startup pass - silently arms native device-calendar reminders if permission
  /// is already granted.
  Future<void> refreshFromStartup() async {
    if (!_deviceCalendar.isSupported) return;
    if (!await _deviceCalendar.isConnected()) return;
    await refresh();
    await ensureLiveSync();
  }

  /// Keeps the native calendar watchers armed when permissions are granted.
  Future<void> ensureLiveSync() async {
    if (!_deviceCalendar.isSupported) return;
    if (!await _deviceCalendar.isConnected()) return;
    await _deviceCalendar.startWatching();
    await _deviceCalendar.scheduleBackgroundSync();
  }

  /// Syncs local notifications with upcoming native device calendar events.
  Future<void> refresh() async {
    if (_refreshInFlight) return;
    _refreshInFlight = true;
    try {
      await _recordElapsedOfflineReminders();

      if (!_deviceCalendar.isSupported) return;

      // Alerts switched off: drop anything armed and stay out of the way.
      if (!alertsEnabled) {
        await _cancelArmed();
        return;
      }
      if (!await _deviceCalendar.isConnected()) {
        await cancelAll();
        return;
      }
      if (!_push.isLocalNotificationsReady) return;
      await ensureLiveSync();

      Get.addTranslations(AppTranslations().keys);
      await _push.createAndroidChannel(
        AndroidNotificationChannel(
          _channelId,
          AppLocales.calendar.channelName.tr,
          description: AppLocales.calendar.channelDescription.tr,
          importance: Importance.high,
        ),
      );

      final now = DateTime.now();
      final meetings = await _deviceCalendar.upcomingEvents(
        horizon: horizon,
        includeAllDay: false,
      );
      final triggered = _prunedTriggeredOfflineReminders(now);

      // Events AtomicOS created itself (atom meeting dates, next meetings)
      // already carry a calendar reminder - skip them so the user never gets
      // two notifications for the same meeting.
      final managedEventIds = _storage
          .getCalendarEventLinks()
          .values
          .whereType<Map>()
          .map((link) => link['event_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet();

      // Desired: timed upcoming meetings not managed by Atom linking and not already fired.
      final desired = <String, CalendarMeeting>{};
      for (final meeting in meetings) {
        if (!meeting.isTimed || !meeting.start.isAfter(now)) continue;
        if (managedEventIds.contains(meeting.eventId)) continue;
        final dedupeKey = _offlineDedupeKey(
          title: meeting.title,
          startUtc: meeting.start.toUtc(),
        );
        if (dedupeKey != null && triggered.containsKey(dedupeKey)) continue;
        desired[meeting.eventId] = meeting;
      }

      final tracked = _storage.getMeetingReminders();
      final leadMinutes = _storage.getMeetingAlertLeadMinutes();

      // Drop reminders whose meeting vanished, moved, or whose lead time
      // changed in Settings (they get re-armed below with the new lead).
      for (final eventId in tracked.keys.toList()) {
        final saved = _savedEntry(tracked[eventId]);
        final meeting = desired[eventId];
        final savedLead = (saved['lead'] as num?)?.toInt();
        if (meeting == null ||
            meeting.start.toIso8601String() != saved['start']?.toString() ||
            savedLead != leadMinutes) {
          final id = (saved['notification_id'] as num?)?.toInt();
          if (id != null) await _push.cancelLocalNotification(id);
          tracked.remove(eventId);
        }
      }

      // Arm the missing ones (if lead window already elapsed for an imminent
      // upcoming meeting, notify shortly rather than dropping it silently).
      for (final meeting in desired.values) {
        if (tracked.containsKey(meeting.eventId)) continue;
        final notificationId = _notificationIdFor(meeting.eventId);
        final candidateFireAt = meeting.start.subtract(leadTime);
        final fireAt = candidateFireAt.isAfter(now)
            ? candidateFireAt
            : now.add(const Duration(seconds: 5));
        await _push.scheduleLocalNotification(
          id: notificationId,
          when: fireAt,
          title: AppLocales.calendar.reminderTitle.tr,
          body: AppLocales.calendar.reminderBody.trParams({
            'title': meeting.title,
            'time': _formatTime(meeting.start),
          }),
          details: NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              AppLocales.calendar.channelName.tr,
              channelDescription: AppLocales.calendar.channelDescription.tr,
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          payload: meeting.eventId,
        );
        tracked[meeting.eventId] = {
          'start': meeting.start.toIso8601String(),
          'notification_id': notificationId,
          'title': meeting.title,
          'lead': leadMinutes,
        };
      }

      _storage.setMeetingReminders(tracked);
    } catch (error) {
      debugPrint('🗓️ [MeetingReminder] refresh failed: $error');
    } finally {
      _refreshInFlight = false;
    }
  }

  /// Cancels every armed reminder (disconnect, logout, …).
  Future<void> cancelAll() async {
    await _cancelArmed();
    await _deviceCalendar.stopWatching();
    await _deviceCalendar.cancelBackgroundSync();
  }

  /// Cancels whatever is armed but leaves the connection + watchers alone
  /// (used when meeting alerts are switched off in Settings).
  Future<void> _cancelArmed() async {
    final tracked = _storage.getMeetingReminders();
    for (final entry in tracked.values) {
      final saved = _savedEntry(entry);
      final id = (saved['notification_id'] as num?)?.toInt();
      if (id != null) await _push.cancelLocalNotification(id);
    }
    _storage.setMeetingReminders(<String, dynamic>{});
  }

  /// True when an offline local reminder for this meeting already fired (or its
  /// scheduled fire time elapsed while offline), so returning online never fires a
  /// duplicate notification in foreground.
  bool wasTriggeredOffline({required String title, required String startAtIso}) {
    final startUtc = DateTime.tryParse(startAtIso)?.toUtc();
    if (startUtc == null) return false;

    final key = _offlineDedupeKey(title: title, startUtc: startUtc);
    if (key == null) return false;

    final now = DateTime.now();
    final recorded = _prunedTriggeredOfflineReminders(now);
    if (recorded.containsKey(key)) return true;

    final armed = _storage.getMeetingReminders();
    for (final entry in armed.values) {
      final saved = _savedEntry(entry);
      final savedTitle = saved['title']?.toString() ?? '';
      final savedStart = DateTime.tryParse(saved['start']?.toString() ?? '');
      if (savedStart == null) continue;

      final savedLead = (saved['lead'] as num?)?.toInt() ?? leadTime.inMinutes;
      final fireAt = savedStart.subtract(Duration(minutes: savedLead));
      if (!fireAt.isAfter(now)) {
        final armedKey = _offlineDedupeKey(
          title: savedTitle,
          startUtc: savedStart.toUtc(),
        );
        if (armedKey == key) return true;
      }
    }
    return false;
  }

  /// Captures any armed local reminder whose fire moment already passed so it
  /// is remembered even after switching back online and cancelling local alerts.
  Future<void> _recordElapsedOfflineReminders() async {
    final now = DateTime.now();
    final recorded = _prunedTriggeredOfflineReminders(now);
    final armed = _storage.getMeetingReminders();
    var changed = false;

    for (final entry in armed.values) {
      final saved = _savedEntry(entry);
      final title = saved['title']?.toString() ?? '';
      final start = DateTime.tryParse(saved['start']?.toString() ?? '');
      if (start == null) continue;

      final savedLead = (saved['lead'] as num?)?.toInt() ?? leadTime.inMinutes;
      final fireAt = start.subtract(Duration(minutes: savedLead));
      if (fireAt.isAfter(now)) continue;

      final key = _offlineDedupeKey(title: title, startUtc: start.toUtc());
      if (key == null || recorded.containsKey(key)) continue;

      recorded[key] = start.toUtc().toIso8601String();
      changed = true;
    }

    if (changed) {
      _storage.setTriggeredOfflineReminders(recorded);
    }
  }

  Map<String, dynamic> _prunedTriggeredOfflineReminders(DateTime now) {
    final cutoffUtc = now.toUtc().subtract(const Duration(hours: 24));
    final stored = _storage.getTriggeredOfflineReminders();
    final pruned = <String, dynamic>{};
    var changed = false;

    stored.forEach((key, value) {
      final startUtc = DateTime.tryParse(value?.toString() ?? '')?.toUtc();
      if (startUtc != null && startUtc.isAfter(cutoffUtc)) {
        pruned[key] = value;
      } else {
        changed = true;
      }
    });

    if (changed) {
      _storage.setTriggeredOfflineReminders(pruned);
    }
    return pruned;
  }

  static String? _offlineDedupeKey({
    required String title,
    required DateTime startUtc,
  }) {
    final normalizedTitle = title.trim().toLowerCase();
    if (normalizedTitle.isEmpty) return null;
    final utcMinute = DateTime.utc(
      startUtc.year,
      startUtc.month,
      startUtc.day,
      startUtc.hour,
      startUtc.minute,
    ).toIso8601String();
    return '$normalizedTitle|$utcMinute';
  }

  static Map<String, dynamic> _savedEntry(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  static int _notificationIdFor(String eventId) =>
      notificationIdBase + (eventId.hashCode.abs() % 20000);

  static String _formatTime(DateTime time) => AppDateTime.formatLocalTime(time);
}
