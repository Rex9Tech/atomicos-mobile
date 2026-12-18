// test/services/device_calendar_service_test.dart
//
// The device-calendar sync workflow: meetings are written through the native
// CalendarContract bridge (mocked here), one event per atom, kept in sync on
// later edits and removable - with the atom→event link persisted locally.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/models/models.dart';
import 'package:atomicos_mobile/services/device_calendar.service.dart';
import 'package:atomicos_mobile/services/storage.service.dart';

import '../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeStorageService storage;
  late DeviceCalendarService service;

  // Controllable fake of the native bridge.
  bool permissionGranted = true;
  List<Map<String, Object?>> calendars = [];
  List<Map<String, Object?>> upcomingRawEvents = [];
  final List<MethodCall> calls = [];
  String? nextEventId;

  setUp(() {
    Get.testMode = true;
    storage = FakeStorageService();
    storage.setCalendarConnected(true);
    storage.setCalendarSelectedIds(const ['1', '2']);
    Get.put<StorageService>(storage);
    service = DeviceCalendarService();
    service.debugSupportedOverride = true;
    Get.put<DeviceCalendarService>(service);

    permissionGranted = true;
    nextEventId = 'evt-100';
    upcomingRawEvents = [];
    calendars = [
      {
        'id': '1',
        'name': 'Personal',
        'accountName': 'me@gmail.com',
        'isReadOnly': false,
      },
      {
        'id': '2',
        'name': 'Holidays',
        'accountName': 'me@gmail.com',
        'isReadOnly': true,
      },
    ];
    calls.clear();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(deviceCalendarChannel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'hasPermissions':
        case 'requestPermissions':
          return permissionGranted;
        case 'listCalendars':
          return calendars;
        case 'createOrUpdateEvent':
          return nextEventId;
        case 'deleteEvent':
        case 'startWatching':
          return true;
        case 'listUpcomingEvents':
          return upcomingRawEvents;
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

  test('sync creates the event, persists the link, remembers the calendar',
      () async {
    final start = DateTime(2026, 10, 5, 14, 30);

    final result = await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: start,
    );

    expect(result, CalendarSyncResult.synced);
    final link = service.linkFor('atom-1');
    expect(link, isNotNull);
    expect(link!.eventId, 'evt-100');
    expect(link.calendarId, '1');
    expect(link.date, start);

    final upsert = calls.lastWhere((c) => c.method == 'createOrUpdateEvent');
    final args = Map<String, Object?>.from(upsert.arguments as Map);
    expect(args['calendarId'], '1');
    expect(args['eventId'], isNull, reason: 'first sync creates a new event');
    expect(args['startMillis'], start.millisecondsSinceEpoch);
    expect(args['reminderMinutes'], 10);

    // The first writable calendar became the persisted target.
    expect(storage.getCalendarTarget()?['id'], '1');
    expect(service.targetCalendar?.name, 'Personal');
  });

  test('re-sync updates the SAME event instead of creating another',
      () async {
    await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 14),
    );
    await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 16),
    );

    final upserts =
        calls.where((c) => c.method == 'createOrUpdateEvent').toList();
    expect(upserts.length, 2);
    expect(
      Map<String, Object?>.from(upserts.last.arguments as Map)['eventId'],
      'evt-100',
      reason: 'the update must target the existing event',
    );
    expect(service.linkFor('atom-1')?.date, DateTime(2026, 10, 5, 16));
  });

  test('remove deletes the event and clears the link', () async {
    await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 14),
    );

    final removed = await service.removeMeeting('atom-1');

    expect(removed, isTrue);
    expect(service.linkFor('atom-1'), isNull);
    final deletes = calls.where((c) => c.method == 'deleteEvent').toList();
    expect(deletes, isNotEmpty);
    expect(
      Map<String, Object?>.from(deletes.last.arguments as Map)['eventId'],
      'evt-100',
    );
  });

  test('syncNextMeeting creates a separate event and persists its own link',
      () async {
    final start = DateTime(2026, 12, 2, 15, 30);

    final result = await service.syncNextMeeting(
      atomId: 'atom-1',
      title: 'Next meeting · Standup',
      start: start,
    );

    expect(result, CalendarSyncResult.synced);
    final link = service.nextMeetingLinkFor('atom-1');
    expect(link, isNotNull);
    expect(link!.eventId, 'evt-100');
    expect(link.date, start);
    // The atom's own meeting-date link stays untouched.
    expect(service.linkFor('atom-1'), isNull);
    final upsert = calls.lastWhere((c) => c.method == 'createOrUpdateEvent');
    final args = Map<String, Object?>.from(upsert.arguments as Map);
    expect(args['reminderMinutes'], 10);
  });

  test('syncNextMeeting re-sync updates the same next-meeting event',
      () async {
    await service.syncNextMeeting(
      atomId: 'atom-1',
      title: 'Next meeting',
      start: DateTime(2026, 12, 2, 15),
    );
    await service.syncNextMeeting(
      atomId: 'atom-1',
      title: 'Next meeting',
      start: DateTime(2026, 12, 2, 17),
    );

    final upserts =
        calls.where((c) => c.method == 'createOrUpdateEvent').toList();
    expect(upserts.length, 2);
    expect(
      Map<String, Object?>.from(upserts.last.arguments as Map)['eventId'],
      'evt-100',
      reason: 'the update must target the existing next-meeting event',
    );
    expect(
      service.nextMeetingLinkFor('atom-1')?.date,
      DateTime(2026, 12, 2, 17),
    );
  });

  test('permission refusal surfaces permissionDenied and writes nothing',
      () async {
    permissionGranted = false;

    final result = await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 14),
    );

    expect(result, CalendarSyncResult.permissionDenied);
    expect(calls.any((c) => c.method == 'createOrUpdateEvent'), isFalse);
    expect(service.linkFor('atom-1'), isNull);
  });

  test('no writable calendar surfaces needCalendar', () async {
    calendars = [
      {
        'id': '2',
        'name': 'Holidays',
        'accountName': '',
        'isReadOnly': true,
      },
    ];

    final result = await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 14),
    );

    expect(result, CalendarSyncResult.needCalendar);
  });

  test('changing the target calendar re-homes the event', () async {
    await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 14),
    );
    calendars = [
      ...calendars,
      {
        'id': '3',
        'name': 'Work',
        'accountName': 'me@work.com',
        'isReadOnly': false,
      },
    ];
    await service.setTargetCalendar(
      const DeviceCalendar(id: '3', name: 'Work'),
    );

    await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 14),
    );

    // Old event removed, fresh one created in the new calendar.
    expect(calls.where((c) => c.method == 'deleteEvent'), isNotEmpty);
    final upsert = calls.lastWhere((c) => c.method == 'createOrUpdateEvent');
    final args = Map<String, Object?>.from(upsert.arguments as Map);
    expect(args['calendarId'], '3');
    expect(args['eventId'], isNull);
    expect(service.linkFor('atom-1')?.calendarId, '3');
  });

  test('links survive a new service instance (persisted)', () async {
    await service.syncMeeting(
      atomId: 'atom-1',
      title: 'Standup',
      start: DateTime(2026, 10, 5, 14),
    );

    final revived = DeviceCalendarService();
    revived.debugSupportedOverride = true;
    revived.onInit();

    expect(revived.linkFor('atom-1')?.eventId, 'evt-100');
    expect(revived.linkFor('atom-1')?.date, DateTime(2026, 10, 5, 14));
  });

  test('upcomingEvents keeps timed meetings and excludes all-day or blank events',
      () async {
    final now = DateTime(2026, 12, 8, 9, 0);
    upcomingRawEvents = [
      {
        'eventId': 'evt-holiday',
        'calendarId': '2',
        'title': 'Public Holiday',
        'startMillis': now.millisecondsSinceEpoch,
        'endMillis': now.add(const Duration(hours: 24)).millisecondsSinceEpoch,
        'allDay': true,
      },
      {
        'eventId': 'evt-blank',
        'calendarId': '1',
        'title': '   ',
        'startMillis': now.millisecondsSinceEpoch,
        'endMillis': now.add(const Duration(minutes: 30)).millisecondsSinceEpoch,
        'allDay': false,
      },
      {
        'eventId': 'evt-meeting',
        'calendarId': '1',
        'title': 'Product Sync',
        'startMillis': now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
        'endMillis': now.add(const Duration(hours: 2)).millisecondsSinceEpoch,
        'allDay': false,
      },
    ];

    final events = await service.upcomingEvents(includeAllDay: false);

    expect(events.map((e) => e.eventId), equals(['evt-meeting']));
    expect(events.single.title, 'Product Sync');
  });

  test('parses meeting contacts and matches active meeting windows', () async {
    final now = DateTime(2026, 12, 11, 10, 0);
    upcomingRawEvents = [
      {
        'eventId': 'evt-later',
        'calendarId': '1',
        'title': 'Afternoon Planning',
        'startMillis': now.add(const Duration(hours: 3)).millisecondsSinceEpoch,
        'endMillis': now.add(const Duration(hours: 4)).millisecondsSinceEpoch,
        'allDay': false,
        'contacts': const [],
      },
      {
        'eventId': 'evt-now',
        'calendarId': '1',
        'title': 'Guts 1:1',
        'startMillis': now.add(const Duration(minutes: 5)).millisecondsSinceEpoch,
        'endMillis': now.add(const Duration(minutes: 35)).millisecondsSinceEpoch,
        'allDay': false,
        'contacts': [
          {
            'email': '  GUTS@Example.COM ',
            'name': 'Guts',
            'rsvp_status': 'accepted',
            'is_current_user': false,
          },
          {
            'email': 'invalid-room',
            'name': 'Room 4',
          },
        ],
      },
    ];

    final events = await service.upcomingEvents(includeAllDay: false);
    final active = CalendarMeeting.findActiveMeeting(events, now: now);

    expect(active?.eventId, 'evt-now');
    expect(active?.contacts.length, 1);
    expect(active?.contacts.single.email, 'guts@example.com');
    expect(active?.contacts.single.toApiJson()['name'], 'Guts');
  });

  group('Per-account calendar isolation and selection', () {
    test('adopts OS permission automatically unless explicitly disconnected',
        () async {
      storage.clearCalendarConnection();
      storage.setCalendarExplicitlyDisconnected(false);
      permissionGranted = true;

      expect(await service.hasPermissions(), isTrue);
      expect(await service.isConnected(), isTrue);
      expect(service.isAllCalendarsMode, isTrue);

      await service.disconnectForCurrentUser();
      expect(await service.isConnected(), isFalse);
      expect(await service.upcomingEvents(), isEmpty);
    });

    test(
        'cross-account isolation hides previous user calendar on account switch',
        () async {
      storage.clearCalendarConnection();
      storage.setCalendarExplicitlyDisconnected(false);
      calendars = [
        {
          'id': 'cal-alice',
          'name': 'Alice Calendar',
          'accountName': 'alice@example.com',
          'isReadOnly': false,
        },
      ];
      final now = DateTime(2026, 12, 11, 10, 0);
      upcomingRawEvents = [
        {
          'eventId': 'evt-alice',
          'calendarId': 'cal-alice',
          'title': 'Alice Private Meeting',
          'startMillis': now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
          'endMillis': now.add(const Duration(hours: 2)).millisecondsSinceEpoch,
          'allDay': false,
        },
      ];

      storage.setUserData(
        UserModel(id: 'user-a', email: 'alice@example.com'),
      );
      final outcome = await service.connectForCurrentUser();
      expect(outcome, CalendarConnectOutcome.connectedAutoMatched);
      expect(await service.isConnected(), isTrue);
      expect(
        (await service.upcomingEvents()).map((e) => e.eventId),
        equals(['evt-alice']),
      );

      storage.setUserData(
        UserModel(id: 'user-b', email: 'bob@example.com'),
      );
      expect(await service.isConnected(), isFalse);
      expect(await service.upcomingEvents(), isEmpty);
    });

    test(
        'connectForCurrentUser connects all syncable calendars and prefers signed-in email target',
        () async {
      storage.clearCalendarConnection();
      calendars = [
        {
          'id': 'cal-other',
          'name': 'iCloud',
          'accountName': 'iCloud',
          'isReadOnly': false,
        },
        {
          'id': 'cal-match-account',
          'name': 'Work',
          'accountName': 'rex@atomicos.io',
          'isReadOnly': false,
        },
        {
          'id': 'cal-match-name',
          'name': 'rex@atomicos.io',
          'accountName': 'Google',
          'isReadOnly': true,
        },
      ];
      storage.setUserData(
        UserModel(id: 'user-rex', email: 'REX@atomicos.io'),
      );

      final outcome = await service.connectForCurrentUser();

      expect(outcome, CalendarConnectOutcome.connectedAutoMatched);
      expect(await service.isConnected(), isTrue);
      expect(service.isAllCalendarsMode, isTrue);
      expect(
        service.selectedCalendarIds,
        equals(['cal-other', 'cal-match-account', 'cal-match-name']),
      );
      expect(service.targetCalendar?.id, 'cal-match-account');
    });

    test(
        'connectForCurrentUser returns needsCalendarPicker only when device has no calendars',
        () async {
      storage.clearCalendarConnection();
      calendars = [];
      storage.setUserData(
        UserModel(id: 'user-guest', email: 'guest@example.com'),
      );

      final outcome = await service.connectForCurrentUser();

      expect(outcome, CalendarConnectOutcome.needsCalendarPicker);
      expect(await service.isConnected(), isFalse);
      expect(service.selectedCalendarIds, isEmpty);
    });

    test('upcomingEvents filters to subset when selected manually and respects includeAllDay', () async {
      storage.clearCalendarConnection();
      storage.setUserData(
        UserModel(id: 'user-a', email: 'alice@example.com'),
      );
      await service.setSelectedCalendarIds(const ['cal-selected']);
      expect(calls.any((c) => c.method == 'startWatching'), isTrue);

      final now = DateTime(2026, 12, 11, 10, 0);
      upcomingRawEvents = [
        {
          'eventId': 'evt-kept',
          'calendarId': 'cal-selected',
          'title': 'Synced Meeting',
          'startMillis': now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
          'endMillis': now.add(const Duration(hours: 2)).millisecondsSinceEpoch,
          'allDay': false,
        },
        {
          'eventId': 'evt-allday',
          'calendarId': 'cal-selected',
          'title': 'Team Offsite',
          'startMillis': now.millisecondsSinceEpoch,
          'endMillis': now.add(const Duration(days: 1)).millisecondsSinceEpoch,
          'allDay': true,
        },
        {
          'eventId': 'evt-hidden',
          'calendarId': 'cal-unselected',
          'title': 'Hidden Personal Event',
          'startMillis': now.add(const Duration(hours: 1)).millisecondsSinceEpoch,
          'endMillis': now.add(const Duration(hours: 2)).millisecondsSinceEpoch,
          'allDay': false,
        },
      ];

      final withAllDay = await service.upcomingEvents(includeAllDay: true);
      expect(withAllDay.map((e) => e.eventId), equals(['evt-allday', 'evt-kept']));

      final timedOnly = await service.upcomingEvents(includeAllDay: false);
      expect(timedOnly.map((e) => e.eventId), equals(['evt-kept']));
    });

    test('disconnectForCurrentUser clears connection state and selected IDs',
        () async {
      await service.setSelectedCalendarIds(const ['1', '2']);
      expect(await service.isConnected(), isTrue);

      await service.disconnectForCurrentUser();

      expect(await service.isConnected(), isFalse);
      expect(service.selectedCalendarIds, isEmpty);
      expect(storage.getCalendarConnected(), isFalse);
      expect(storage.getCalendarOwnerUserId(), isNull);
      expect(storage.getCalendarExplicitlyDisconnected(), isTrue);
    });
  });

  group('per-reminder calendar CRUD sync', () {
    test('creates, updates in-place, and deletes reminder events for meetings and tasks', () async {
      final futureDue = DateTime.now().add(const Duration(days: 2));
      final updatedDue = futureDue.add(const Duration(hours: 3));

      final res1 = await service.syncRemindersForAtom(
        atomId: 'atom-r1',
        atomTitle: 'Weekly Board',
        reminders: [
          {
            'id': 'rem_1',
            'title': 'Budget Follow-up',
            'kind': 'meeting',
            'status': 'confirmed',
            'completed': false,
            'due_at': futureDue.toUtc().toIso8601String(),
          },
          {
            'id': 'rem_2',
            'title': 'Send deck',
            'kind': 'task',
            'status': 'confirmed',
            'completed': false,
            'remind_at': futureDue.toUtc().toIso8601String(),
          },
        ],
      );

      expect(res1, CalendarSyncResult.synced);
      expect(service.reminderLinkFor('atom-r1', 'rem_1')?.eventId, 'evt-100');
      expect(service.reminderLinkFor('atom-r1', 'rem_2')?.eventId, 'evt-100');

      final upserts = calls.where((c) => c.method == 'createOrUpdateEvent').toList();
      expect(upserts.length, 2);
      final taskArgs = Map<String, Object?>.from(upserts[1].arguments as Map);
      expect(
        (taskArgs['endMillis'] as int) - (taskArgs['startMillis'] as int),
        const Duration(minutes: 30).inMilliseconds,
      );

      calls.clear();
      await service.syncRemindersForAtom(
        atomId: 'atom-r1',
        atomTitle: 'Weekly Board',
        reminders: [
          {
            'id': 'rem_1',
            'title': 'Budget Follow-up v2',
            'kind': 'meeting',
            'status': 'confirmed',
            'completed': false,
            'due_at': updatedDue.toUtc().toIso8601String(),
          },
        ],
      );

      final updateCall = calls.lastWhere((c) => c.method == 'createOrUpdateEvent');
      final updateArgs = Map<String, Object?>.from(updateCall.arguments as Map);
      expect(updateArgs['eventId'], 'evt-100');
      expect(updateArgs['title'], 'Budget Follow-up v2');

      calls.clear();
      await service.syncRemindersForAtom(
        atomId: 'atom-r1',
        atomTitle: 'Weekly Board',
        reminders: [
          {
            'id': 'rem_1',
            'title': 'Budget Follow-up v2',
            'kind': 'meeting',
            'status': 'dismissed',
            'completed': false,
            'due_at': updatedDue.toUtc().toIso8601String(),
          },
        ],
      );

      expect(calls.any((c) => c.method == 'deleteEvent'), isTrue);
      expect(service.reminderLinkFor('atom-r1', 'rem_1'), isNull);

      await service.syncReminderEvent(
        atomId: 'atom-r1',
        reminderId: 'rem_3',
        title: 'Cleanup Check',
        start: futureDue,
      );
      expect(service.reminderLinkFor('atom-r1', 'rem_3'), isNotNull);

      await service.removeAllReminderEventsForAtom('atom-r1');
      expect(service.reminderLinkFor('atom-r1', 'rem_3'), isNull);
    });

    test('deletes orphaned reminder calendar links removed from atom reminders', () async {
      final futureDue = DateTime.now().add(const Duration(days: 2));

      await service.syncRemindersForAtom(
        atomId: 'atom-orphan',
        atomTitle: 'Roadmap Review',
        reminders: [
          {
            'id': 'rem_keep',
            'title': 'Follow-up call',
            'kind': 'meeting',
            'status': 'confirmed',
            'completed': false,
            'due_at': futureDue.toUtc().toIso8601String(),
          },
          {
            'id': 'rem_drop',
            'title': 'Send summary',
            'kind': 'task',
            'status': 'confirmed',
            'completed': false,
            'due_at': futureDue.add(const Duration(hours: 2)).toUtc().toIso8601String(),
          },
        ],
      );
      expect(service.reminderLinkFor('atom-orphan', 'rem_keep'), isNotNull);
      expect(service.reminderLinkFor('atom-orphan', 'rem_drop'), isNotNull);

      calls.clear();
      await service.syncRemindersForAtom(
        atomId: 'atom-orphan',
        atomTitle: 'Roadmap Review',
        reminders: [
          {
            'id': 'rem_keep',
            'title': 'Follow-up call',
            'kind': 'meeting',
            'status': 'confirmed',
            'completed': false,
            'due_at': futureDue.toUtc().toIso8601String(),
          },
        ],
      );

      expect(calls.any((c) => c.method == 'deleteEvent'), isTrue);
      expect(service.reminderLinkFor('atom-orphan', 'rem_keep'), isNotNull);
      expect(service.reminderLinkFor('atom-orphan', 'rem_drop'), isNull);
    });
  });

  test('upcomingEvents deduplicates identical slots and prefers richer contact lists', () async {
    final start = DateTime.now().add(const Duration(hours: 2));
    final end = start.add(const Duration(hours: 1));
    final startMs = start.millisecondsSinceEpoch;
    final endMs = end.millisecondsSinceEpoch;
    upcomingRawEvents = [
      {
        'eventId': 'e-dup-1',
        'calendarId': '1',
        'title': 'Friday weekly meeting',
        'startMs': startMs,
        'endMs': endMs,
        'allDay': false,
        'contacts': <Map<String, Object?>>[],
      },
      {
        'eventId': 'e-dup-2',
        'calendarId': '2',
        'title': 'Friday weekly meeting',
        'startMs': startMs,
        'endMs': endMs,
        'allDay': false,
        'contacts': [
          {'name': 'Rex', 'email': 'rex@example.com'},
        ],
      },
    ];

    final events = await service.upcomingEvents(horizon: const Duration(days: 3));
    expect(events.length, 1);
    expect(events.first.eventId, 'e-dup-2');
    expect(events.first.contacts.length, 1);
  });

  test('buildAiCalendarSnapshot returns connected=false when calendar is disconnected', () async {
    await service.disconnectForCurrentUser();

    final snapshot = await service.buildAiCalendarSnapshot();
    expect(snapshot, equals({'connected': false}));
  });

  test('buildAiCalendarSnapshot reads 180-day live events with deduplication and contacts', () async {
    final start = DateTime.now().add(const Duration(days: 45));
    final end = start.add(const Duration(hours: 1));
    upcomingRawEvents = [
      {
        'eventId': 'e-45d',
        'calendarId': '1',
        'title': 'Nova Quarterly Sync',
        'startMs': start.millisecondsSinceEpoch,
        'endMs': end.millisecondsSinceEpoch,
        'allDay': false,
        'contacts': [
          {'name': 'Harris', 'email': 'harris@example.com'},
        ],
      },
    ];

    final snapshot = await service.buildAiCalendarSnapshot();
    expect(snapshot, isNotNull);
    expect(snapshot!['connected'], isTrue);
    expect(snapshot['horizon_days'], DeviceCalendarService.aiLookaheadDays);
    expect(calls.last.arguments['endMillis'], isNotNull);
    final events = snapshot['events'] as List<Map<String, dynamic>>;
    expect(events.length, 1);
    expect(events.first['title'], 'Nova Quarterly Sync');
    expect(events.first['contacts'], equals(['Harris']));
  });
}
