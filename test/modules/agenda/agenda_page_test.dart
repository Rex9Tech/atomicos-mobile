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
}
