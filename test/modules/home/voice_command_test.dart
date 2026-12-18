import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/constants/constants.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/ai/services/ai.service.dart';
import 'package:atomicos_mobile/modules/home/widgets/voice_command_sheet.dart';
import 'package:atomicos_mobile/services/services.dart';

import '../../mocks/test_services.dart';

class _RecordingSpeechService extends FakeSpeechService {
  @override
  Future<ESpeechListenResult> startListening({
    String seed = '',
    String? capturePath,
    bool allowOfflineCapture = false,
    bool liveStt = true,
  }) async {
    isListening.value = true;
    liveText.value = seed;
    return ESpeechListenResult.started;
  }

  @override
  Future<void> stopListening({Duration? finalPhraseGrace}) async {
    isListening.value = false;
  }

  @override
  Future<void> cancelListening() async {
    isListening.value = false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingSpeechService speech;
  late FakeAiService ai;

  setUp(() {
    Get.testMode = true;
    Get.addTranslations(AppTranslations().keys);
    Get.locale = const Locale('en', 'US');
    speech = _RecordingSpeechService();
    ai = FakeAiService();
    Get.put<SpeechService>(speech);
    Get.put<AiService>(ai);
    Get.put<PermissionService>(FakePermissionService());
  });

  tearDown(Get.reset);

  test('VoiceCommandParser detects and strips "Atom go" trigger variants', () {
    expect(VoiceCommandParser.containsExecuteTrigger('Open Harris space atom go'), isTrue);
    expect(VoiceCommandParser.containsExecuteTrigger('Summary of today, Atom Go!'), isTrue);
    expect(VoiceCommandParser.containsExecuteTrigger('Atomic OS go'), isTrue);
    expect(VoiceCommandParser.containsExecuteTrigger('Summary of today meetings'), isFalse);

    expect(
      VoiceCommandParser.stripExecuteTrigger('Open Harris space, atom go!'),
      'Open Harris space',
    );
  });

  testWidgets('VoiceCommandSheet auto-executes on "atom go" and after silence delay', (
    tester,
  ) async {
    final executed = <VoiceCommandResult>[];
    ai.voiceCommandResult = const VoiceCommandResult(
      action: 'ask',
      prompt: 'Summary of today meetings',
      profileKey: 'exec_brief',
    );

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Scaffold(
          body: VoiceCommandSheet(
            silenceDelay: const Duration(milliseconds: 500),
            speechService: speech,
            aiService: ai,
            onExecuteCommand: (res) async => executed.add(res),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(AppVoiceWaveform), findsOneWidget);
    expect(find.byType(AppSendButton), findsOneWidget);
    expect(find.byType(AppButton), findsNothing);
    expect(find.byType(AppScrollView), findsNothing);
    expect(find.text(AppLocales.ai.voiceCommandHint.tr), findsOneWidget);

    // Tapping AppSendButton while transcript is empty does nothing.
    await tester.tap(find.byType(AppSendButton));
    await tester.pump();
    expect(executed, isEmpty);

    // Speaking "atom go" executes immediately without waiting for silence timer
    speech.liveText.value = 'Summary of today meetings atom go';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(executed.length, 1);
    expect(ai.routedVoiceTranscripts, ['Summary of today meetings']);
    expect(executed.first.profileKey, 'exec_brief');

    // Second sheet: tapping AppSendButton after capturing speech executes immediately
    final manualExecuted = <VoiceCommandResult>[];
    ai.voiceCommandResult = const VoiceCommandResult(
      action: 'open_search',
      prompt: 'Find budget note',
    );

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Scaffold(
          body: VoiceCommandSheet(
            key: const ValueKey('send_button_sheet'),
            silenceDelay: const Duration(seconds: 5),
            speechService: speech,
            aiService: ai,
            onExecuteCommand: (res) async => manualExecuted.add(res),
          ),
        ),
      ),
    );
    await tester.pump();
    speech.liveText.value = 'Find budget note';
    await tester.pump();
    await tester.tap(find.byType(AppSendButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(manualExecuted.length, 1);
    expect(manualExecuted.first.action, 'open_search');

    // Third sheet: silence timeout auto-executes after 400ms
    final silenceExecuted = <VoiceCommandResult>[];
    ai.voiceCommandResult = const VoiceCommandResult(
      action: 'open_space',
      prompt: 'Open Harris space',
      route: '/molecule?molecule_id=sp-1',
      label: 'Opening Harris...',
      targetId: 'sp-1',
    );

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: Scaffold(
          body: VoiceCommandSheet(
            key: const ValueKey('silence_sheet'),
            silenceDelay: const Duration(milliseconds: 400),
            speechService: speech,
            aiService: ai,
            onExecuteCommand: (res) async => silenceExecuted.add(res),
          ),
        ),
      ),
    );
    await tester.pump();
    speech.liveText.value = 'Open Harris space';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 450));

    expect(silenceExecuted.length, 1);
    expect(silenceExecuted.first.action, 'open_space');
    expect(silenceExecuted.first.targetId, 'sp-1');

    // Dismissing/unmounting the sheet stops active speech capture cleanly.
    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        theme: Design.theme.light,
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );
    await tester.pump();
    expect(speech.isListening.value, isFalse);
  });
}
