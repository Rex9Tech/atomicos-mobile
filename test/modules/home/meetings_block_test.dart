// test/modules/home/meetings_block_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/locales/app_locales.dart';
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

AtomModel _atom(
  String id,
  String title, {
  bool summarised = true,
  String status = 'ready',
  int? durationSecs,
  int? participantsCount,
}) {
  return AtomModel(
    id: id,
    title: title,
    source: 'meeting',
    status: status,
    durationSecs: durationSecs,
    participantsCount: participantsCount,
    createdAt: DateTime.now().toIso8601String(),
    updatedAt: DateTime.now().toIso8601String(),
    summaryBlocks: summarised
        ? [
            {'type': 'summary', 'text': '## Key takeaways\nAgreed on launch date.'},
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

  testWidgets('recent recorded meetings fallback renders informative cards when no upcoming events exist', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
          calendarConnected: false,
          upcoming: const [],
          previous: [
            _atom(
              'a1',
              'Weekly sync',
              durationSecs: 900,
              participantsCount: 3,
            ),
            _atom(
              'a2',
              'Client call',
              summarised: false,
              status: 'failed',
            ),
          ],
          onSeeAll: () {},
          onConnect: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Weekly sync'), findsOneWidget);
    expect(find.text('15m'), findsOneWidget);
    expect(find.text('3 speakers'), findsOneWidget);
    expect(find.text('Key takeaways Agreed on launch date.'), findsOneWidget);
    expect(find.text('Summary'), findsOneWidget);

    expect(find.text('Client call'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Summary failed. Tap to retry.'), findsOneWidget);
  });

  testWidgets('without connection and without previous meetings shows the connect CTA', (
    tester,
  ) async {
    var connected = false;
    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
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

  testWidgets('upcoming with events shows the next-up hero and compact rows without redundant toggle', (
    tester,
  ) async {
    final start = DateTime.now().add(const Duration(hours: 3));
    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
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
    expect(find.text('Previous'), findsNothing);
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

  testWidgets('all-day events display All day without missed-meeting warning and yield Next Up to today timed meetings', (
    tester,
  ) async {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));

    // Only an all-day event today -> shows "All day" and NO missed-meeting prompt.
    await tester.pumpWidget(
      _wrap(
        MeetingsBlock(
          calendarConnected: true,
          upcoming: [
            {
              'id': 'allday-1',
              'title': 'Company Offsite',
              'start': todayStart.toIso8601String(),
              'end': tomorrowStart.toIso8601String(),
              'all_day': true,
            },
          ],
          previous: const [],
          onSeeAll: () {},
          onConnect: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Company Offsite'), findsOneWidget);
    expect(find.text('All day'), findsOneWidget);
    expect(find.text(AppLocales.home.missedStartTitle.tr), findsNothing);
    expect(find.text('00:00 - 00:00'), findsNothing);

    // When a timed meeting exists later today alongside the all-day event,
    // the timed meeting takes Next Up and the all-day event appears in compact rows with "All day".
    final timedStart = DateTime(now.year, now.month, now.day, 23, 30);
    if (timedStart.isAfter(now)) {
      await tester.pumpWidget(
        _wrap(
          MeetingsBlock(
            calendarConnected: true,
            upcoming: [
              {
                'id': 'allday-1',
                'title': 'Company Offsite',
                'start': todayStart.toIso8601String(),
                'end': tomorrowStart.toIso8601String(),
                'all_day': true,
              },
              {
                'id': 'timed-1',
                'title': 'Late Night Sync',
                'start': timedStart.toIso8601String(),
                'end': timedStart.add(const Duration(minutes: 25)).toIso8601String(),
                'all_day': false,
              },
            ],
            previous: const [],
            onSeeAll: () {},
            onConnect: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Late Night Sync'), findsOneWidget);
      expect(find.text('Company Offsite'), findsOneWidget);
      expect(find.text('All day'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Late Night Sync')).dy,
        lessThan(tester.getTopLeft(find.text('Company Offsite')).dy),
      );
    }
  });
}
