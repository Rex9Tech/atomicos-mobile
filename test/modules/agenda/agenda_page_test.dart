// test/modules/agenda/agenda_page_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/agenda/controllers/agenda.controller.dart';
import 'package:atomicos_mobile/modules/agenda/pages/agenda.page.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/services/home.service.dart';

import '../../mocks/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeHomeService fakeHome;

  setUp(() {
    Get.testMode = true;
    fakeHome = FakeHomeService();
    fakeHome.pages.add([
      AtomModel.fromJson({
        'id': 'atom-1',
        'title': 'API Sync with Guts',
        'source': 'meeting',
        'status': 'completed',
        'meeting_started_at': '2026-12-10T09:00:00Z',
        'entities': {
          'people': ['Guts', 'Speaker 1'],
        },
        'created_at': '2026-12-10T09:00:00Z',
        'updated_at': '2026-12-10T09:00:00Z',
      }),
    ]);
    fakeHome.fakeReminders.add({
      'id': 'rem-1',
      'atom_id': 'atom-1',
      'atom_title': 'API Sync with Guts',
      'title': 'Send revised API schema',
      'status': 'confirmed',
      'completed': false,
      'due_at': '2026-12-15T10:00:00Z',
    });

    Get.put<HomeService>(fakeHome);
    Get.put<AgendaController>(AgendaController());
  });

  tearDown(Get.reset);

  testWidgets(
    'AgendaPage renders Timeline calendar strip, People grouping without noise labels, and centralized Reminders',
    (tester) async {
      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          theme: Design.theme.light,
          home: const AgendaPage(),
        ),
      );
      await tester.pumpAndSettle();

      final controller = Get.find<AgendaController>();

      // Timeline tab displays recorded meetings.
      expect(find.text('API Sync with Guts'), findsOneWidget);

      // People tab extracts Guts and ignores generic Speaker 1.
      controller.setActiveTab('people');
      await tester.pumpAndSettle();
      expect(find.text('Guts'), findsOneWidget);
      expect(find.text('Speaker 1'), findsNothing);

      // Reminders tab shows active reminder and supports in-place completion toggle.
      controller.setActiveTab('reminders');
      await tester.pumpAndSettle();
      expect(find.text('Send revised API schema'), findsOneWidget);

      await controller.toggleReminder('atom-1', 'rem-1', true);
      expect(fakeHome.recordedReminderUpdates.last['completed'], isTrue);
      expect(controller.activeRemindersCount, 0);
      expect(controller.completedRemindersCount, 1);
    },
  );

  test('AgendaController merges people across meetings by verified participant email', () {
    final controller = Get.find<AgendaController>();
    controller.previous.assignAll([
      AtomModel.fromJson({
        'id': 'a-1',
        'title': 'First Sync',
        'source': 'meeting',
        'status': 'completed',
        'meeting_started_at': '2026-12-09T09:00:00Z',
        'contacts': [
          {
            'id': 'p-1',
            'contact_id': 'c-guts',
            'display_name': 'guts',
            'email': 'guts@example.com',
            'source': 'calendar',
          },
        ],
        'entities': {
          'people': ['Noisy Transcript Name'],
        },
        'created_at': '2026-12-09T09:00:00Z',
        'updated_at': '2026-12-09T09:00:00Z',
      }),
      AtomModel.fromJson({
        'id': 'a-2',
        'title': 'Second Sync',
        'source': 'meeting',
        'status': 'completed',
        'meeting_started_at': '2026-12-10T09:00:00Z',
        'contacts': [
          {
            'id': 'p-2',
            'contact_id': 'c-guts',
            'display_name': 'Guts Band',
            'email': 'GUTS@Example.COM',
            'source': 'calendar',
          },
        ],
        'created_at': '2026-12-10T09:00:00Z',
        'updated_at': '2026-12-10T09:00:00Z',
      }),
    ]);

    final groups = controller.peopleGroups;

    expect(groups.length, 1);
    expect(groups.single.email, 'guts@example.com');
    expect(groups.single.meetings.length, 2);
    expect(controller.previous.first.peopleNames, equals(['guts']));
  });

  testWidgets(
    'AgendaPage Show all toggle hides calendar strip, Today splits Upcoming/Previous, and completed reminders hide edit',
    (tester) async {
      final now = DateTime.now();
      final todayAt10 = DateTime(now.year, now.month, now.day, 10, 0);
      final todayUpcomingStart = now.hour < 22
          ? now.add(const Duration(hours: 1))
          : DateTime(now.year, now.month, now.day, 23, 50);
      final todayUpcomingEnd = now.hour < 22
          ? todayUpcomingStart.add(const Duration(hours: 1))
          : DateTime(now.year, now.month, now.day, 23, 59);
      final pastDay = now.subtract(const Duration(days: 5));
      final pastAt11 = DateTime(pastDay.year, pastDay.month, pastDay.day, 11, 0);

      final controller = Get.find<AgendaController>();
      controller.previous.assignAll([
        AtomModel.fromJson({
          'id': 'atom-today',
          'title': 'Today Sync',
          'source': 'meeting',
          'status': 'completed',
          'meeting_started_at': todayAt10.toUtc().toIso8601String(),
          'created_at': todayAt10.toUtc().toIso8601String(),
          'updated_at': todayAt10.toUtc().toIso8601String(),
        }),
        AtomModel.fromJson({
          'id': 'atom-past',
          'title': 'Old Sync',
          'source': 'meeting',
          'status': 'completed',
          'meeting_started_at': pastAt11.toUtc().toIso8601String(),
          'created_at': pastAt11.toUtc().toIso8601String(),
          'updated_at': pastAt11.toUtc().toIso8601String(),
        }),
      ]);
      controller.upcoming.assignAll([
        {
          'id': 'ev-today',
          'title': 'Later Today Review',
          'start': todayUpcomingStart.toUtc().toIso8601String(),
          'end': todayUpcomingEnd.toUtc().toIso8601String(),
          'all_day': now.hour >= 23,
        },
      ]);
      controller.reminders.add({
        'id': 'rem-done',
        'atom_id': 'atom-1',
        'atom_title': 'API Sync with Guts',
        'title': 'Completed follow-up',
        'status': 'confirmed',
        'completed': true,
        'due_at': '2026-12-12T10:00:00Z',
      });

      await tester.pumpWidget(
        GetMaterialApp(
          translations: AppTranslations(),
          locale: const Locale('en', 'US'),
          theme: Design.theme.light,
          home: const AgendaPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Default Show all mode hides week strip and calendar navigation arrows.
      expect(controller.isShowingAll, isTrue);
      expect(find.byIcon(Design.icons.calendar), findsNothing);
      expect(find.textContaining('All meetings'), findsOneWidget);

      // Toggle off Show all -> jumps to Today, showing calendar controls and both sections.
      controller.toggleShowAll();
      await tester.pumpAndSettle();
      expect(controller.isShowingAll, isFalse);
      expect(find.byIcon(Design.icons.calendar), findsOneWidget);
      expect(find.textContaining('Upcoming'), findsOneWidget);
      expect(find.textContaining('Previous'), findsOneWidget);

      // Selecting a past date shows only its day header (no Upcoming/Previous split headers).
      controller.selectDate(pastDay);
      await tester.pumpAndSettle();
      expect(find.text('Old Sync'), findsOneWidget);
      expect(find.textContaining('Upcoming'), findsNothing);
      expect(find.textContaining('Previous'), findsNothing);

      // Completed reminders do not expose the edit icon and guard editReminder.
      controller.setActiveTab('reminders');
      controller.showCompletedReminders.value = true;
      await tester.pumpAndSettle();
      expect(find.text('Completed follow-up'), findsOneWidget);
      expect(find.byIcon(Design.icons.edit), findsNothing);
      final blocked = await controller.editReminder(
        atomId: 'atom-1',
        reminderId: 'rem-done',
        title: 'Should not update',
      );
      expect(blocked, isFalse);
    },
  );

  test('AgendaController.isEventStillUpcoming moves ended today events to previous', () {
    final now = DateTime(2026, 12, 18, 18, 27);
    final morningEnded = {
      'title': 'Morning Sync',
      'start': DateTime(2026, 12, 18, 10, 0),
      'end': DateTime(2026, 12, 18, 11, 0),
      'all_day': false,
    };
    final tonightUpcoming = {
      'title': 'Friday weekly meeting',
      'start': DateTime(2026, 12, 18, 19, 30),
      'end': DateTime(2026, 12, 18, 20, 30),
      'all_day': false,
    };
    final allDayToday = {
      'title': 'Offsite Day',
      'start': DateTime(2026, 12, 18, 0, 0),
      'end': DateTime(2026, 12, 19, 0, 0),
      'all_day': true,
    };

    expect(AgendaController.isEventStillUpcoming(morningEnded, now), isFalse);
    expect(AgendaController.isEventStillUpcoming(tonightUpcoming, now), isTrue);
    expect(AgendaController.isEventStillUpcoming(allDayToday, now), isTrue);
  });
}
