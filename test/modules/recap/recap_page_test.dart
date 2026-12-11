// test/modules/recap/recap_page_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/config/config.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/home/data/models/models.dart';
import 'package:atomicos_mobile/modules/recap/recap.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Get.reset);

  test('AtomRecapModel parses counts, top_neuron, top_keywords, and persona', () {
    final recap = AtomRecapModel.fromJson({
      'period': 'year',
      'period_label': '2026',
      'atoms_count': 60,
      'meetings_count': 52,
      'notes_count': 8,
      'total_minutes': 5300,
      'busiest_weekday': 'Wednesday',
      'unique_people_count': 26,
      'top_people': [
        {'name': 'Sarah', 'count': 12},
      ],
      'top_keywords': [
        {'name': 'launch', 'count': 9},
      ],
      'top_neuron': {'id': 'cat-1', 'name': 'Product', 'atoms_count': 18},
      'persona_key': 'connector',
    });

    expect(recap.period, 'year');
    expect(recap.meetingsCount, 52);
    expect(recap.totalMinutes, 5300);
    expect(recap.busiestWeekday, 'Wednesday');
    expect(recap.uniquePeopleCount, 26);
    expect(recap.topNeuron?.name, 'Product');
    expect(recap.topKeywords.single.name, 'launch');
    expect(recap.personaKey, 'connector');
  });

  test('PrepBriefModel & AtomModel share fields parse cleanly', () {
    final brief = PrepBriefModel.fromJson({
      'title': 'Q2 Launch',
      'has_history': true,
      'summary': 'Agreed on pricing.',
      'bullets': ['Ship Friday'],
      'open_actions': [
        {
          'atom_id': 'atom-1',
          'atom_title': 'Pricing Sync',
          'reminder_id': 'rem_1',
          'title': 'Send deck',
        },
      ],
      'related_atoms': [
        {
          'id': 'atom-1',
          'title': 'Pricing Sync',
          'source': 'meeting',
          'date': '2026-12-07T00:00:00Z',
        },
      ],
    });
    final atom = AtomModel.fromJson({
      'id': 'atom-1',
      'title': 'Pricing Sync',
      'source': 'meeting',
      'status': 'completed',
      'share_token': 'abc123',
      'share_url': 'https://example.com/s/abc123',
      'created_at': '2026-12-07T00:00:00Z',
      'updated_at': '2026-12-07T00:00:00Z',
    });

    expect(brief.hasHistory, isTrue);
    expect(brief.openActions.single.title, 'Send deck');
    expect(brief.relatedAtoms.single.id, 'atom-1');
    expect(atom.shareToken, 'abc123');
    expect(atom.shareUrl, 'https://example.com/s/abc123');
  });

  testWidgets('RecapPage renders story metrics without overflow', (tester) async {
    Get.testMode = true;

    final fake = _TestRecapController(
      const AtomRecapModel(
        period: 'week',
        periodLabel: 'Dec 1 - Dec 7',
        atomsCount: 12,
        meetingsCount: 9,
        notesCount: 3,
        totalMinutes: 420,
        busiestWeekday: 'Wednesday',
        uniquePeopleCount: 7,
        topKeywords: [RecapCountEntry(name: 'design', count: 5)],
        topPeople: [RecapCountEntry(name: 'Sarah', count: 4)],
        topNeuron: RecapTopNeuron(id: 'n1', name: 'Core', atomsCount: 6),
        personaKey: 'connector',
      ),
    );
    Get.put<RecapController>(fake);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const RecapPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('9 meetings'), findsOneWidget);
    expect(find.text('420 minutes'), findsOneWidget);
    expect(find.text('Wednesday was your busiest day'), findsOneWidget);
    expect(find.text('You met 7 people'), findsOneWidget);
    expect(find.text('Connector'), findsOneWidget);
  });

  testWidgets('RecapPage highlights notes hero for note-only period', (
    tester,
  ) async {
    Get.testMode = true;

    final fake = _TestRecapController(
      const AtomRecapModel(
        period: 'week',
        periodLabel: 'Dec 1 - Dec 7',
        atomsCount: 4,
        meetingsCount: 0,
        notesCount: 4,
        totalMinutes: 0,
        busiestWeekday: 'Friday',
        uniquePeopleCount: 0,
        personaKey: 'spark_writer',
      ),
    );
    Get.put<RecapController>(fake);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const RecapPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('4 notes'), findsOneWidget);
    expect(find.text('0 meetings'), findsNothing);
    expect(find.text('0 minutes'), findsNothing);
  });

  testWidgets('RecapPage highlights 1 atom and hides 0-meeting / weekday claims for single upload', (
    tester,
  ) async {
    Get.testMode = true;

    final fake = _TestRecapController(
      const AtomRecapModel(
        period: 'week',
        periodLabel: 'Dec 1 - Dec 7',
        atomsCount: 1,
        meetingsCount: 0,
        notesCount: 0,
        totalMinutes: 0,
        busiestWeekday: 'Tuesday',
        uniquePeopleCount: 0,
        personaKey: 'steady_builder',
      ),
    );
    Get.put<RecapController>(fake);

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const RecapPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 note'), findsOneWidget);
    expect(find.text('0 meetings'), findsNothing);
    expect(find.text('0 minutes'), findsNothing);
    expect(find.textContaining('busiest day'), findsNothing);
    expect(
      find.text('People appear as you capture meetings'),
      findsNothing,
    );
    expect(find.text('Turn every meeting into clarity'), findsOneWidget);
  });

  test('AppConfig.resolveWebsiteUrl derives URL dynamically without hardcoding', () {
    expect(
      AppConfig.resolveWebsiteUrl(webBaseUrl: 'https://brand.example.org/'),
      'https://brand.example.org',
    );
    expect(
      AppConfig.resolveWebsiteUrl(
        fromEmail: 'support@brand.example.org',
        apiBaseUrl: 'https://api.brand.example.org',
      ),
      'https://brand.example.org',
    );
    expect(
      AppConfig.resolveWebsiteUrl(apiBaseUrl: 'https://api.brand.example.org'),
      'https://brand.example.org',
    );
    expect(
      AppConfig.resolveWebsiteUrl(apiBaseUrl: 'http://localhost:3000'),
      '',
    );
  });
}

class _TestRecapController extends GetxController implements RecapController {
  _TestRecapController(AtomRecapModel model) {
    recap.value = model;
    isLoading.value = false;
  }

  @override
  final RxString period = 'week'.obs;

  @override
  final RxBool isLoading = false.obs;

  @override
  final RxBool hasError = false.obs;

  @override
  final Rxn<AtomRecapModel> recap = Rxn<AtomRecapModel>();

  @override
  final RxInt activeSlide = 0.obs;

  @override
  Future<void> load() async {}

  @override
  Future<void> setPeriod(String next) async {
    period.value = next;
  }

  @override
  String personaLabel(String key) => 'Connector';

  @override
  Future<void> copyRecapSummary() async {}
}
