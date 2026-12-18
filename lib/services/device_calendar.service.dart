// lib/services/device_calendar.service.dart
import 'dart:async';
import 'dart:io';

import 'package:add_2_calendar/add_2_calendar.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/constants.dart';
import '../helpers/date_time.helper.dart';
import 'storage.service.dart';

/// Native bridge to the DEVICE calendar provider (Android CalendarContract).
/// Public + const so tests can mock the channel by name.
const MethodChannel deviceCalendarChannel = MethodChannel('atomicos/calendar');

/// A calendar available on the device.
class DeviceCalendar {
  const DeviceCalendar({
    required this.id,
    required this.name,
    this.accountName = '',
    this.isReadOnly = false,
  });

  final String id;
  final String name;
  final String accountName;
  final bool isReadOnly;

  factory DeviceCalendar.fromMap(Map<dynamic, dynamic> map) => DeviceCalendar(
    id: map['id']?.toString() ?? '',
    name: map['name']?.toString() ?? '',
    accountName: map['accountName']?.toString() ?? '',
    isReadOnly: map['isReadOnly'] == true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'account_name': accountName,
    'is_read_only': isReadOnly,
  };

  static DeviceCalendar? fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    if (id.isEmpty) return null;
    return DeviceCalendar(
      id: id,
      name: json['name']?.toString() ?? '',
      accountName: json['account_name']?.toString() ?? '',
      isReadOnly: json['is_read_only'] == true,
    );
  }
}

/// A contact invited to a native device calendar meeting.
class CalendarContact {
  const CalendarContact({
    required this.email,
    this.name = '',
    this.rsvpStatus = 'needs_action',
    this.isCurrentUser = false,
  });

  final String email;
  final String name;
  final String rsvpStatus;
  final bool isCurrentUser;

  String get displayLabel => name.trim().isNotEmpty ? name.trim() : email;

  factory CalendarContact.fromMap(Map<dynamic, dynamic> map) => CalendarContact(
    email: (map['email']?.toString() ?? '').trim().toLowerCase(),
    name: (map['name']?.toString() ?? '').trim(),
    rsvpStatus: (map['rsvp_status']?.toString() ?? 'needs_action').trim().toLowerCase(),
    isCurrentUser: map['is_current_user'] == true,
  );

  Map<String, dynamic> toApiJson() => {
    'email': email,
    if (name.isNotEmpty) 'name': name,
    if (rsvpStatus.isNotEmpty) 'rsvp_status': rsvpStatus,
    if (isCurrentUser) 'is_current_user': true,
  };
}

/// Result of connecting the active AtomicOS user to device calendars.
enum CalendarConnectOutcome {
  /// OS permission granted and device calendar(s) matching the user's email
  /// were automatically selected.
  connectedAutoMatched,

  /// OS permission granted, but no device calendar matched the signed-in email;
  /// UI should present the calendar picker so the user chooses explicitly.
  needsCalendarPicker,

  /// OS calendar permission was denied.
  permissionDenied,

  /// Platform does not support native calendar sync.
  unsupported,
}

/// An upcoming meeting read from the device calendar (the user's Google
/// account events included).
class CalendarMeeting {
  const CalendarMeeting({
    required this.eventId,
    this.calendarId = '',
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.contacts = const [],
  });

  final String eventId;
  final String calendarId;
  final String title;
  final DateTime start;
  final DateTime end;
  final bool allDay;
  final List<CalendarContact> contacts;

  /// A timed meeting with a name - the kind worth reminding about.
  bool get isTimed => !allDay && title.trim().isNotEmpty;

  /// Returns true when a timed meeting has not ended yet or an all-day event
  /// still spans today or later.
  bool isStillUpcoming(DateTime now) {
    if (allDay) {
      final today = DateTime(now.year, now.month, now.day);
      final endDay = DateTime(end.year, end.month, end.day);
      return !endDay.isBefore(today);
    }
    return end.isAfter(now);
  }

  factory CalendarMeeting.fromMap(Map<dynamic, dynamic> map) {
    final rawContacts = map['contacts'];
    final contacts = rawContacts is List
        ? rawContacts
              .whereType<Map>()
              .map(CalendarContact.fromMap)
              .where((contact) => contact.email.contains('@'))
              .toList(growable: false)
        : const <CalendarContact>[];

    return CalendarMeeting(
      eventId: map['eventId']?.toString() ?? '',
      calendarId: map['calendarId']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      start: DateTime.fromMillisecondsSinceEpoch(
        (map['startMillis'] as num?)?.toInt() ?? 0,
      ),
      end: DateTime.fromMillisecondsSinceEpoch(
        (map['endMillis'] as num?)?.toInt() ?? 0,
      ),
      allDay: map['allDay'] == true,
      contacts: contacts,
    );
  }

  /// Picks the timed meeting happening right now (or starting within 15 min /
  /// ended within 10 min) so manual quick-records auto-inherit context.
  static CalendarMeeting? findActiveMeeting(
    List<CalendarMeeting> events, {
    DateTime? now,
  }) {
    final pivot = now ?? DateTime.now();
    CalendarMeeting? closest;
    int? bestDiffSecs;

    for (final meeting in events) {
      if (!meeting.isTimed) continue;
      final inWindow =
          !pivot.isBefore(meeting.start.subtract(const Duration(minutes: 15))) &&
          !pivot.isAfter(meeting.end.add(const Duration(minutes: 10)));
      if (!inWindow) continue;

      final diffSecs = (pivot.difference(meeting.start).inSeconds).abs();
      if (bestDiffSecs == null || diffSecs < bestDiffSecs) {
        bestDiffSecs = diffSecs;
        closest = meeting;
      }
    }
    return closest;
  }
}

/// Result of trying to write a meeting into the device calendar.
enum CalendarSyncResult {
  /// Created or updated - the meeting is now in the device calendar.
  synced,

  /// The user refused calendar access.
  permissionDenied,

  /// No writable calendar exists (or could be resolved) on this device.
  needCalendar,

  /// The write itself failed.
  failed,

  /// Not running on a supported platform.
  unsupported,
}

/// A persisted link between an atom and its event in the device calendar.
class CalendarEventLink {
  const CalendarEventLink({
    required this.atomId,
    required this.calendarId,
    required this.eventId,
    required this.date,
  });

  final String atomId;
  final String calendarId;
  final String eventId;
  final DateTime date;

  Map<String, dynamic> toJson() => {
    'atom_id': atomId,
    'calendar_id': calendarId,
    'event_id': eventId,
    'date': date.toIso8601String(),
  };

  static CalendarEventLink? fromJson(Map<String, dynamic> json) {
    final atomId = json['atom_id']?.toString() ?? '';
    final calendarId = json['calendar_id']?.toString() ?? '';
    final eventId = json['event_id']?.toString() ?? '';
    final date = DateTime.tryParse(json['date']?.toString() ?? '');
    if (atomId.isEmpty || calendarId.isEmpty || eventId.isEmpty || date == null) {
      return null;
    }
    return CalendarEventLink(
      atomId: atomId,
      calendarId: calendarId,
      eventId: eventId,
      date: date,
    );
  }
}

/// The device calendar owns meeting events: this service writes them through
/// the native CalendarContract bridge (so they appear in the built-in calendar
/// app automatically), remembers the atom→event links locally, and falls back
/// to a calendar-app hand-off when access was refused.
class DeviceCalendarService extends GetxService {
  static const int aiLookaheadDays = 180;
  static const int aiMaxSnapshotEvents = 400;

  late final StorageService _storage;

  /// The native bridges exist on Android (CalendarContract) and iOS
  /// (EventKit); tests flip this on.
  @visibleForTesting
  bool debugSupportedOverride = false;

  bool get _supported =>
      debugSupportedOverride || Platform.isAndroid || Platform.isIOS;

  /// Whether the native calendar bridge exists on this platform.
  bool get isSupported => _supported;

  @override
  void onInit() {
    super.onInit();
    _storage = Get.find<StorageService>();
  }

  // ============================================================
  // HAND-OFF FALLBACKS (open the calendar app / prefilled insert)
  // ============================================================

  /// Opens the user's default calendar app (Android Calendar intent / iOS Calendar URL).
  Future<bool> openCalendarApp() async {
    try {
      if (Platform.isIOS) {
        return await launchUrl(
          Uri.parse('calshow://'),
          mode: LaunchMode.externalApplication,
        );
      }
      if (!Platform.isAndroid) return false;
      final intent = AndroidIntent(
        action: 'android.intent.action.MAIN',
        category: 'android.intent.category.APP_CALENDAR',
      );
      await intent.launch();
      return true;
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] openCalendarApp failed: $error');
      return false;
    }
  }

  /// Opens the calendar's "new event" screen prefilled with this meeting.
  /// Used only when calendar access was refused.
  Future<bool> addEvent({
    required String title,
    required DateTime start,
    required DateTime end,
    String? description,
    String? location,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final event = Event(
        title: title,
        description: description,
        location: location,
        startDate: start,
        endDate: end,
      );
      return await Add2Calendar.addEvent2Cal(event);
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] addEvent failed: $error');
      return false;
    }
  }

  // ============================================================
  // NATIVE CALENDAR PROVIDER (silent, automatic)
  // ============================================================

  Future<bool> hasPermissions() async {
    if (!_supported) return false;
    try {
      final granted =
          await deviceCalendarChannel.invokeMethod<bool>('hasPermissions');
      return granted == true;
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] hasPermissions failed: $error');
      return false;
    }
  }

  Future<bool> requestPermissions() async {
    if (!_supported) return false;
    try {
      final granted =
          await deviceCalendarChannel.invokeMethod<bool>('requestPermissions');
      return granted == true;
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] requestPermissions failed: $error');
      return false;
    }
  }

  Future<bool> ensurePermissions() async =>
      (await hasPermissions()) || (await requestPermissions());

  // ============================================================
  // LIVE SYNC (calendar-change observer + background re-arm)
  // ============================================================

  /// Starts the native calendar-change observer: while the app process is
  /// alive, calendar edits trigger an instant reminder refresh.
  Future<void> startWatching() async {
    if (!_supported) return;
    try {
      await deviceCalendarChannel.invokeMethod<bool>('startWatching');
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] startWatching failed: $error');
    }
  }

  /// Stops the native calendar-change observer.
  Future<void> stopWatching() async {
    if (!_supported) return;
    try {
      await deviceCalendarChannel.invokeMethod<bool>('stopWatching');
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] stopWatching failed: $error');
    }
  }

  /// Schedules the periodic (~15 min) background reminder refresh so sync
  /// keeps working when the app process is dead.
  Future<void> scheduleBackgroundSync() async {
    if (!_supported) return;
    try {
      await deviceCalendarChannel.invokeMethod<bool>('scheduleBackgroundSync');
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] scheduleBackgroundSync failed: $error');
    }
  }

  /// Cancels the periodic background refresh (disconnect / logout).
  Future<void> cancelBackgroundSync() async {
    if (!_supported) return;
    try {
      await deviceCalendarChannel.invokeMethod<bool>('cancelBackgroundSync');
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] cancelBackgroundSync failed: $error');
    }
  }

  /// All calendars on the device (including read-only subscribed/shared ones)
  /// so users can filter which calendars AtomicOS reads meetings from.
  Future<List<DeviceCalendar>> allCalendars() async {
    if (!_supported) return const [];
    try {
      final raw = await deviceCalendarChannel
              .invokeMethod<List<dynamic>>('listCalendars') ??
          const [];
      return raw
          .whereType<Map>()
          .map(DeviceCalendar.fromMap)
          .where((calendar) => calendar.id.isNotEmpty)
          .toList(growable: false);
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] allCalendars failed: $error');
      return const [];
    }
  }

  /// Writable calendars on the device (for event creation & target resolution).
  Future<List<DeviceCalendar>> availableCalendars() async {
    final calendars = await allCalendars();
    return calendars.where((calendar) => !calendar.isReadOnly).toList();
  }

  String? _activeUserId() {
    final user = _storage.getUserData();
    final id = user?.id.trim() ?? '';
    if (id.isNotEmpty) return id;
    final email = _storage.getUserEmail()?.trim().toLowerCase() ?? '';
    return email.isNotEmpty ? email : null;
  }

  String? _activeUserEmail() {
    final userEmail = _storage.getUserData()?.email.trim().toLowerCase() ?? '';
    if (userEmail.isNotEmpty) return userEmail;
    final storedEmail = _storage.getUserEmail()?.trim().toLowerCase() ?? '';
    return storedEmail.isNotEmpty ? storedEmail : null;
  }

  /// True when the active AtomicOS user has explicitly connected calendars on
  /// this device (prevents cross-account calendar leaks on shared phones).
  bool get isAccountConnected {
    if (!_storage.getCalendarConnected()) return false;
    final activeId = _activeUserId();
    if (activeId == null) return true;
    return _storage.getCalendarOwnerUserId() == activeId;
  }

  /// True when the active AtomicOS user is syncing across all device calendars.
  bool get isAllCalendarsMode =>
      isAccountConnected && _storage.getCalendarAllMode();

  /// True only when both the active AtomicOS user is connected on this device
  /// AND OS calendar permission is granted. If OS permission was already granted
  /// and no account owns the connection yet (nor was explicitly disconnected),
  /// automatically adopts the permission so device calendar events sync right away.
  Future<bool> isConnected() async {
    if (!_supported) return false;
    if (!await hasPermissions()) return false;
    if (!isAccountConnected) {
      await _ensureAccountAdoptedIfPermitted();
    }
    return isAccountConnected;
  }

  Future<void> _ensureAccountAdoptedIfPermitted() async {
    if (_storage.getCalendarExplicitlyDisconnected()) return;
    final storedOwner = _storage.getCalendarOwnerUserId();
    final activeId = _activeUserId();
    if (storedOwner != null && activeId != null && storedOwner != activeId) {
      return;
    }

    final calendars = await allCalendars();
    final syncable = _syncableCalendars(calendars);
    if (syncable.isEmpty) return;

    final ids = syncable.map((c) => c.id).toList(growable: false);
    await setSelectedCalendarIds(ids, allCalendarsMode: true);
    final preferred = _pickPreferredWritable(syncable);
    if (preferred != null) {
      await setTargetCalendar(preferred);
    }
  }

  /// Selected calendar IDs allowed for the current AtomicOS account.
  List<String> get selectedCalendarIds =>
      isAccountConnected ? _storage.getCalendarSelectedIds() : const [];

  /// Persists the selected calendar IDs for the current AtomicOS account and
  /// ensures the account connection flag is marked active.
  Future<void> setSelectedCalendarIds(
    List<String> ids, {
    bool? allCalendarsMode,
  }) async {
    final clean = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    _storage.setCalendarSelectedIds(clean);
    _storage.setCalendarOwnerUserId(_activeUserId());
    _storage.setCalendarConnected(clean.isNotEmpty);
    _storage.setCalendarAllMode(clean.isNotEmpty && (allCalendarsMode ?? false));
    if (clean.isNotEmpty) {
      _storage.setCalendarExplicitlyDisconnected(false);
    }

    if (clean.isEmpty) {
      await stopWatching();
      await cancelBackgroundSync();
      return;
    }

    final currentTarget = targetCalendar;
    if (currentTarget == null || !clean.contains(currentTarget.id)) {
      final writable = await availableCalendars();
      final preferred = writable.where((c) => clean.contains(c.id)).firstOrNull;
      if (preferred != null) {
        await setTargetCalendar(preferred);
      }
    }
    await startWatching();
  }

  List<DeviceCalendar> _syncableCalendars(List<DeviceCalendar> calendars) {
    final nonFeed = calendars.where((c) {
      final account = c.accountName.trim().toLowerCase();
      return !account.contains('#holiday@group.v.calendar.google.com') &&
          !account.contains('#contacts@group.v.calendar.google.com');
    }).toList(growable: false);
    return nonFeed.isNotEmpty ? nonFeed : calendars;
  }

  DeviceCalendar? _pickPreferredWritable(List<DeviceCalendar> calendars) {
    final writable = calendars.where((c) => !c.isReadOnly).toList(growable: false);
    if (writable.isEmpty) return null;
    final email = _activeUserEmail();
    if (email != null && email.isNotEmpty) {
      final emailMatch = writable
          .where(
            (c) =>
                c.accountName.trim().toLowerCase() == email ||
                c.name.trim().toLowerCase() == email,
          )
          .firstOrNull;
      if (emailMatch != null) return emailMatch;
    }
    return writable.first;
  }

  /// Requests OS calendar permission and connects all syncable calendars on
  /// this device by default so events added in any personal, iCloud, or Google
  /// calendar appear in AtomicOS automatically.
  Future<CalendarConnectOutcome> connectForCurrentUser() async {
    if (!_supported) return CalendarConnectOutcome.unsupported;

    final granted = await ensurePermissions();
    if (!granted) return CalendarConnectOutcome.permissionDenied;

    final syncable = _syncableCalendars(await allCalendars());
    if (syncable.isNotEmpty) {
      _storage.setCalendarExplicitlyDisconnected(false);
      await setSelectedCalendarIds(
        syncable.map((c) => c.id).toList(growable: false),
        allCalendarsMode: true,
      );
      final writable = _pickPreferredWritable(syncable);
      if (writable != null) {
        await setTargetCalendar(writable);
      }
      return CalendarConnectOutcome.connectedAutoMatched;
    }

    _storage.setCalendarOwnerUserId(_activeUserId());
    _storage.setCalendarConnected(false);
    _storage.setCalendarAllMode(false);
    _storage.setCalendarSelectedIds(const []);
    return CalendarConnectOutcome.needsCalendarPicker;
  }

  /// Disconnects calendar access for the current AtomicOS session on this
  /// device without revoking OS-level app permissions.
  Future<void> disconnectForCurrentUser() async {
    await stopWatching();
    await cancelBackgroundSync();
    _storage.clearCalendarConnection();
    _storage.setCalendarExplicitlyDisconnected(true);
  }

  /// Reads the live 180-day device calendar schedule directly from the OS
  /// for request-scoped Ask AtomicOS context without persisting on the server.
  Future<Map<String, dynamic>?> buildAiCalendarSnapshot() async {
    if (!_supported) return null;
    if (!await isConnected()) {
      return const {'connected': false};
    }

    try {
      final now = DateTime.now();
      final windowStart = DateTime(now.year, now.month, now.day);
      final endDay = windowStart.add(const Duration(days: aiLookaheadDays));
      final windowEnd = DateTime(endDay.year, endDay.month, endDay.day, 23, 59, 59);
      final events = await upcomingEvents(
        horizon: const Duration(days: aiLookaheadDays),
        windowStart: windowStart,
        includeAllDay: true,
      );

      final payloadEvents = <Map<String, dynamic>>[];
      for (final meeting in events.take(aiMaxSnapshotEvents)) {
        final startIso = AppDateTime.toUtcIso(meeting.start);
        final endIso = AppDateTime.toUtcIso(meeting.end);
        if (startIso == null || endIso == null) continue;
        final contactLabels = meeting.contacts
            .map((c) => c.name.trim().isNotEmpty ? c.name.trim() : c.email.trim())
            .where((label) => label.isNotEmpty)
            .toSet()
            .toList(growable: false);
        payloadEvents.add({
          'title': meeting.title,
          'starts_at': startIso,
          'ends_at': endIso,
          'all_day': meeting.allDay,
          if (contactLabels.isNotEmpty) 'contacts': contactLabels,
        });
      }

      return {
        'connected': true,
        'horizon_days': aiLookaheadDays,
        'window_start': AppDateTime.toUtcIso(windowStart),
        'window_end': AppDateTime.toUtcIso(windowEnd),
        'events': payloadEvents,
      };
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] buildAiCalendarSnapshot skipped: $error');
      return null;
    }
  }

  /// Upcoming events from the device calendar between [windowStart] (defaults
  /// to 15 minutes ago so ongoing meetings stay visible) and `now + horizon`.
  Future<List<CalendarMeeting>> upcomingEvents({
    Duration horizon = const Duration(hours: 48),
    DateTime? windowStart,
    bool includeAllDay = true,
  }) async {
    if (!_supported) return const [];
    if (!await isConnected()) return const [];
    final allMode = isAllCalendarsMode;
    final allowedIds = selectedCalendarIds.toSet();
    if (!allMode && allowedIds.isEmpty) return const [];

    try {
      final now = DateTime.now();
      final start = windowStart ?? now.subtract(const Duration(minutes: 15));
      final raw = await deviceCalendarChannel
              .invokeMethod<List<dynamic>>('listUpcomingEvents', {
        'startMillis': start.millisecondsSinceEpoch,
        'endMillis': now.add(horizon).millisecondsSinceEpoch,
      }) ??
          const [];
      final filtered = raw
          .whereType<Map>()
          .map(CalendarMeeting.fromMap)
          .where(
            (meeting) =>
                meeting.eventId.isNotEmpty &&
                meeting.title.trim().isNotEmpty &&
                (includeAllDay || meeting.isTimed) &&
                (allMode || allowedIds.contains(meeting.calendarId)),
          )
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));

      final deduped = <String, CalendarMeeting>{};
      for (final meeting in filtered) {
        final key =
            '${meeting.title.trim().toLowerCase()}|'
            '${meeting.start.millisecondsSinceEpoch}|'
            '${meeting.end.millisecondsSinceEpoch}|'
            '${meeting.allDay}';
        final existing = deduped[key];
        if (existing == null ||
            meeting.contacts.length > existing.contacts.length) {
          deduped[key] = meeting;
        }
      }
      return deduped.values.toList(growable: false);
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] upcomingEvents failed: $error');
      return const [];
    }
  }

  DeviceCalendar? get targetCalendar {
    final raw = _storage.getCalendarTarget();
    if (raw == null) return null;
    return DeviceCalendar.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<void> setTargetCalendar(DeviceCalendar calendar) async {
    _storage.setCalendarTarget(calendar.toJson());
    final cleanId = calendar.id.trim();
    if (cleanId.isNotEmpty && isAccountConnected) {
      final current = selectedCalendarIds;
      if (!current.contains(cleanId)) {
        await setSelectedCalendarIds(
          [...current, cleanId],
          allCalendarsMode: isAllCalendarsMode,
        );
      }
    }
  }

  /// Resolves where events go: prefers the saved pick if still selected and
  /// writable, then the first writable selected calendar, else first writable.
  Future<DeviceCalendar?> _resolveTarget() async {
    final calendars = await availableCalendars();
    if (calendars.isEmpty) return null;
    final allowedIds = selectedCalendarIds.toSet();
    final saved = targetCalendar;
    if (saved != null &&
        (allowedIds.isEmpty || allowedIds.contains(saved.id))) {
      for (final calendar in calendars) {
        if (calendar.id == saved.id) return calendar;
      }
    }
    final chosen =
        calendars.where((c) => allowedIds.contains(c.id)).firstOrNull ??
        calendars.first;
    await setTargetCalendar(chosen);
    return chosen;
  }

  // ============================================================
  // ATOM ↔ EVENT LINKS (persisted)
  // ============================================================

  CalendarEventLink? linkFor(String atomId) {
    final raw = _storage.getCalendarEventLinks()[atomId];
    if (raw is! Map) return null;
    return CalendarEventLink.fromJson(Map<String, dynamic>.from(raw));
  }

  void _saveLink(CalendarEventLink link) {
    final links = _storage.getCalendarEventLinks();
    links[link.atomId] = link.toJson();
    _storage.setCalendarEventLinks(links);
  }

  void _clearLink(String atomId) {
    final links = _storage.getCalendarEventLinks();
    if (links.remove(atomId) != null) {
      _storage.setCalendarEventLinks(links);
    }
  }

  // ============================================================
  // SYNC
  // ============================================================

  /// Creates (or updates) this atom's event in the device calendar - silently,
  /// keeping exactly ONE event per atom, updated on every later edit.
  Future<CalendarSyncResult> syncMeeting({
    required String atomId,
    required String title,
    required DateTime start,
    Duration duration = const Duration(hours: 1),
    String? description,
  }) async {
    if (!_supported) return CalendarSyncResult.unsupported;
    if (!await isConnected()) return CalendarSyncResult.permissionDenied;

    final calendar = await _resolveTarget();
    if (calendar == null) return CalendarSyncResult.needCalendar;

    // An event that lives in a different calendar is re-homed into the new one.
    var existing = linkFor(atomId);
    if (existing != null && existing.calendarId != calendar.id) {
      await removeMeeting(atomId);
      existing = null;
    }

    try {
      final eventId = await deviceCalendarChannel
          .invokeMethod<String>('createOrUpdateEvent', {
            'calendarId': calendar.id,
            'eventId': existing?.eventId,
            'title': title,
            'description': description,
            'startMillis': start.millisecondsSinceEpoch,
            'endMillis': start.add(duration).millisecondsSinceEpoch,
            'reminderMinutes': _storage.getMeetingAlertLeadMinutes(),
          });
      if (eventId == null || eventId.isEmpty) {
        return CalendarSyncResult.failed;
      }
      _saveLink(
        CalendarEventLink(
          atomId: atomId,
          calendarId: calendar.id,
          eventId: eventId,
          date: start,
        ),
      );
      return CalendarSyncResult.synced;
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] syncMeeting failed: $error');
      return CalendarSyncResult.failed;
    }
  }

  /// Removes this atom's event from the device calendar (if it has one).
  Future<bool> removeMeeting(String atomId) async {
    final link = linkFor(atomId);
    if (link == null) return true;
    if (!_supported) return false;
    try {
      await deviceCalendarChannel.invokeMethod<bool>('deleteEvent', {
        'calendarId': link.calendarId,
        'eventId': link.eventId,
      });
      // Deleted - or already gone from the calendar - either way we stop
      // tracking it.
      _clearLink(atomId);
      return true;
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] removeMeeting failed: $error');
      return false;
    }
  }

  /// Creates (or updates) the atom's NEXT-MEETING event - the date mentioned
  /// in the AI summary - kept separate from the atom's own meeting-date event.
  Future<CalendarSyncResult> syncNextMeeting({
    required String atomId,
    required String title,
    required DateTime start,
    Duration duration = const Duration(hours: 1),
    String? description,
  }) async {
    if (!_supported) return CalendarSyncResult.unsupported;
    if (!await isConnected()) return CalendarSyncResult.permissionDenied;

    final calendar = await _resolveTarget();
    if (calendar == null) return CalendarSyncResult.needCalendar;

    final linkKey = nextMeetingKey(atomId);
    var existing = linkFor(linkKey);
    if (existing != null && existing.calendarId != calendar.id) {
      await _deleteLinkedEvent(linkKey);
      existing = null;
    }

    try {
      final eventId = await deviceCalendarChannel
          .invokeMethod<String>('createOrUpdateEvent', {
            'calendarId': calendar.id,
            'eventId': existing?.eventId,
            'title': title,
            'description': description,
            'startMillis': start.millisecondsSinceEpoch,
            'endMillis': start.add(duration).millisecondsSinceEpoch,
            'reminderMinutes': _storage.getMeetingAlertLeadMinutes(),
          });
      if (eventId == null || eventId.isEmpty) {
        return CalendarSyncResult.failed;
      }
      _saveLink(
        CalendarEventLink(
          atomId: linkKey,
          calendarId: calendar.id,
          eventId: eventId,
          date: start,
        ),
      );
      return CalendarSyncResult.synced;
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] syncNextMeeting failed: $error');
      return CalendarSyncResult.failed;
    }
  }

  /// The persisted next-meeting link for an atom (null until created).
  CalendarEventLink? nextMeetingLinkFor(String atomId) =>
      linkFor(nextMeetingKey(atomId));

  /// The storage key for an atom's next-meeting event link.
  static String nextMeetingKey(String atomId) => 'next_meeting:$atomId';

  /// Storage key for a specific smart reminder synced to the device calendar.
  static String reminderKey(String atomId, String reminderId) =>
      'reminder:$atomId:$reminderId';

  CalendarEventLink? reminderLinkFor(String atomId, String reminderId) =>
      linkFor(reminderKey(atomId, reminderId));

  /// Creates or updates a single confirmed reminder's calendar event.
  Future<CalendarSyncResult> syncReminderEvent({
    required String atomId,
    required String reminderId,
    required String title,
    required DateTime start,
    Duration duration = const Duration(hours: 1),
    String? description,
  }) => _upsertLinkedEvent(
    linkKey: reminderKey(atomId, reminderId),
    title: title,
    start: start,
    duration: duration,
    description: description,
  );

  /// Removes a reminder's calendar event and cleans up its stored link.
  Future<void> removeReminderEvent(String atomId, String reminderId) async {
    await _deleteLinkedEvent(reminderKey(atomId, reminderId));
  }

  /// Removes all calendar events linked to [atomId] (meeting, legacy next-meeting,
  /// and all per-reminder events) when an atom is deleted.
  Future<void> removeAllReminderEventsForAtom(String atomId) async {
    await removeMeeting(atomId);
    final prefix = 'reminder:$atomId:';
    final keys = _storage.getCalendarEventLinks().keys.where(
      (k) => k == nextMeetingKey(atomId) || k.startsWith(prefix),
    ).toList(growable: false);
    for (final key in keys) {
      await _deleteLinkedEvent(key);
    }
  }

  /// Reconciles every reminder on an atom with the device calendar:
  /// creates/updates confirmed active meeting reminders and deletes any
  /// dismissed or completed ones.
  Future<CalendarSyncResult> syncRemindersForAtom({
    required String atomId,
    required String atomTitle,
    required List<Map<String, dynamic>> reminders,
    String? description,
  }) async {
    if (!_supported) return CalendarSyncResult.unsupported;
    if (!await isConnected()) return CalendarSyncResult.permissionDenied;

    // Retire legacy single-event link so edits/deletes never leave duplicates.
    if (linkFor(nextMeetingKey(atomId)) != null) {
      await _deleteLinkedEvent(nextMeetingKey(atomId));
    }

    var overall = CalendarSyncResult.synced;
    final now = DateTime.now();
    final seenKeys = <String>{};

    for (var i = 0; i < reminders.length; i++) {
      final item = reminders[i];
      final reminderId =
          item[ApiKeys.id]?.toString().trim().isNotEmpty == true
          ? item[ApiKeys.id].toString().trim()
          : 'rem_${i + 1}';
      final key = reminderKey(atomId, reminderId);
      seenKeys.add(key);
      final status =
          item[AtomKeys.status]?.toString().toLowerCase() ??
          AtomReminderStatuses.confirmed;
      final completed = item[AtomKeys.completed] == true;
      final kind =
          item[AtomKeys.kind]?.toString().toLowerCase() ??
          AtomReminderKinds.task;
      final dueRaw = item[AtomKeys.dueAt]?.toString().trim() ?? '';
      final remindRaw = item[AtomKeys.remindAt]?.toString().trim() ?? '';
      final dueIso = dueRaw.isNotEmpty ? dueRaw : remindRaw;
      final start = DateTime.tryParse(dueIso)?.toLocal();
      final existing = reminderLinkFor(atomId, reminderId);

      final isActiveConfirmed =
          status == AtomReminderStatuses.confirmed && !completed;
      if (!isActiveConfirmed || start == null) {
        if (existing != null) {
          await _deleteLinkedEvent(key);
        }
        continue;
      }

      if (start.isBefore(now.subtract(const Duration(minutes: 15))) &&
          existing == null) {
        continue;
      }

      final cleanTitle = item[AtomKeys.title]?.toString().trim() ?? '';
      final eventTitle = cleanTitle.isNotEmpty ? cleanTitle : atomTitle;
      final eventDuration = kind == AtomReminderKinds.meeting
          ? const Duration(hours: 1)
          : const Duration(minutes: 30);
      final result = await syncReminderEvent(
        atomId: atomId,
        reminderId: reminderId,
        title: eventTitle,
        start: start,
        duration: eventDuration,
        description: description,
      );
      if (result != CalendarSyncResult.synced) {
        overall = result;
      }
    }

    final prefix = 'reminder:$atomId:';
    final orphanedKeys = _storage.getCalendarEventLinks().keys
        .where((k) => k.startsWith(prefix) && !seenKeys.contains(k))
        .toList(growable: false);
    for (final staleKey in orphanedKeys) {
      await _deleteLinkedEvent(staleKey);
    }

    return overall;
  }

  Future<CalendarSyncResult> _upsertLinkedEvent({
    required String linkKey,
    required String title,
    required DateTime start,
    Duration duration = const Duration(hours: 1),
    String? description,
  }) async {
    if (!_supported) return CalendarSyncResult.unsupported;
    if (!await isConnected()) return CalendarSyncResult.permissionDenied;

    final calendar = await _resolveTarget();
    if (calendar == null) return CalendarSyncResult.needCalendar;

    var existing = linkFor(linkKey);
    if (existing != null && existing.calendarId != calendar.id) {
      await _deleteLinkedEvent(linkKey);
      existing = null;
    }

    try {
      final eventId = await deviceCalendarChannel
          .invokeMethod<String>('createOrUpdateEvent', {
            'calendarId': calendar.id,
            'eventId': existing?.eventId,
            'title': title,
            'description': description,
            'startMillis': start.millisecondsSinceEpoch,
            'endMillis': start.add(duration).millisecondsSinceEpoch,
            'reminderMinutes': _storage.getMeetingAlertLeadMinutes(),
          });
      if (eventId == null || eventId.isEmpty) {
        return CalendarSyncResult.failed;
      }
      _saveLink(
        CalendarEventLink(
          atomId: linkKey,
          calendarId: calendar.id,
          eventId: eventId,
          date: start,
        ),
      );
      return CalendarSyncResult.synced;
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] _upsertLinkedEvent failed: $error');
      return CalendarSyncResult.failed;
    }
  }

  Future<void> _deleteLinkedEvent(String linkKey) async {
    final link = linkFor(linkKey);
    if (link == null) return;
    try {
      await deviceCalendarChannel.invokeMethod<bool>('deleteEvent', {
        'calendarId': link.calendarId,
        'eventId': link.eventId,
      });
    } catch (error) {
      debugPrint('🗓️ [DeviceCalendar] deleteLinkedEvent failed: $error');
    }
    _clearLink(linkKey);
  }
}
