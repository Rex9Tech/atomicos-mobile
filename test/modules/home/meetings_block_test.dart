// test/modules/home/meetings_block_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/home/data/models/atom.model.dart';
import 'package:atomicos_mobile/modules/home/widgets/meetings_block.dart';

Widget _wrap(Widget child) {
  return GetMaterialApp(
    translations: AppTranslations(),
    locale: const Locale('en', 'US'),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

AtomModel _atom(String id, String title, {bool summarised = true}) {
  return AtomModel(
    id: id,
    title: title,
    source: 'meeting',
    status: 'ready',
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
    summaryBlocks: summarised
        ? [
            {'type': 'summary', 'content': 'ok'},
          ]
        : const [],
  );
}

void main() {
  testWidgets(
    'meetingCountdown formats imminent, same-day hours, tomorrow, and future dates',
    (tester) async {
      await tester.pumpWidget(_wrap(const SizedBox()));
      final now = DateTime(2026, 11, 30, 10, 0);
      expect(
        meetingCountdown(DateTime(2026, 11, 30, 10, 5), now),
        'starting soon',
      );
      expect(meetingCountdown(DateTime(2026, 11, 30, 10, 40), now), 'in 40m');
      expect(meetingCountdown(DateTime(2026, 11, 30, 12, 0), now), 'in 2h');
      expect(
        meetingCountdown(DateTime(2026, 11, 30, 12, 15), now),
        'in 2h 15m',
      );
      // Tomorrow - both within 24h (e.g. evening -> next morning) and > 24h
      expect(
        meetingCountdown(
          DateTime(2026, 12, 1, 9, 0),
          DateTime(2026, 11, 30, 22, 0),
        ),
        'Tomorrow',
      );
      expect(
        meetingCountdown(DateTime(2026, 12, 1, 14, 0), now),
        'Tomorrow',
      );
      // Further out -> meeting date
      expect(
        meetingCountdown(DateTime(2026, 12, 5, 15, 0), now),
        'Dec 5',
      );
      expect(
        meetingCountdown(DateTime(2027, 1, 4, 10, 0), now),
        'Jan 4, 2027',
      );
    },
  );

  testWidgets('previous mode renders meeting rows with state chips', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
          mode: 'previous',
          onModeChanged: (_) {},
          calendarConnected: false,
          upcoming: const [],
          previous: [
            _atom('a1', 'Weekly sync'),
            _atom('a2', 'Client call', summarised: false),
          ],
          onSeeAll: () {},
          onConnect: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Weekly sync'), findsOneWidget);
    expect(find.text('Client call'), findsOneWidget);
    expect(find.text('Summary'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
  });

  testWidgets('upcoming without a connection shows the connect CTA', (
    tester,
  ) async {
    var connected = false;
    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
          mode: 'upcoming',
          onModeChanged: (_) {},
          calendarConnected: false,
          upcoming: const [],
          previous: const [],
          onSeeAll: () {},
          onConnect: () => connected = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cta = find.textContaining('Connect Device Calendar');
    expect(cta, findsOneWidget);

    await tester.tap(cta);
    expect(connected, isTrue);
  });

  testWidgets('upcoming with events shows the next-up hero and toggle fires', (
    tester,
  ) async {
    String? switched;
    final start = DateTime.now().add(const Duration(hours: 3));
    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
          mode: 'upcoming',
          onModeChanged: (value) => switched = value,
          calendarConnected: true,
          upcoming: [
            {
              'id': 'e1',
              'title': 'Design review',
              'start': start.toIso8601String(),
              'end': start.add(const Duration(minutes: 30)).toIso8601String(),
            },
            {
              'id': 'e2',
              'title': '1:1 with Aung',
              'start': start.add(const Duration(hours: 4)).toIso8601String(),
            },
          ],
          previous: const [],
          onSeeAll: () {},
          onConnect: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Design review'), findsOneWidget);
    expect(find.text('1:1 with Aung'), findsOneWidget);
    expect(find.text('NEXT UP'), findsOneWidget);

    await tester.tap(find.text('Previous'));
    expect(switched, 'previous');
  });

  testWidgets('upcoming hides Prep when no previous meeting history and shows it when history exists', (
    tester,
  ) async {
    final start = DateTime.now().add(const Duration(hours: 2));
    final upcoming = [
      {
        'id': 'e1',
        'title': 'Product sync',
        'start': start.toIso8601String(),
      },
    ];

    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
          mode: 'upcoming',
          onModeChanged: (_) {},
          calendarConnected: true,
          upcoming: upcoming,
          previous: const [],
          hasMeetingHistory: false,
          onSeeAll: () {},
          onConnect: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prep'), findsNothing);

    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
          mode: 'upcoming',
          onModeChanged: (_) {},
          calendarConnected: true,
          upcoming: upcoming,
          previous: const [],
          hasMeetingHistory: true,
          onSeeAll: () {},
          onConnect: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Prep'), findsOneWidget);
  });
}
