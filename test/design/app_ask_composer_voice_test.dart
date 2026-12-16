import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/design/design.dart';
import 'package:atomicos_mobile/modules/ai/components/voice_level_bars.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget wrap(Widget child) {
    return GetMaterialApp(
      theme: Design.theme.light,
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('AppAskComposer swaps Mic <-> Send Telegram-style and appends inline Mic', (
    tester,
  ) async {
    final textController = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(() {
      textController.dispose();
      focusNode.dispose();
    });

    var voiceTaps = 0;
    var sendTaps = 0;

    // 1. Empty state: Telegram Mic button instead of Send
    await tester.pumpWidget(
      wrap(
        AppAskComposer(
          textController: textController,
          focusNode: focusNode,
          onChanged: (_) {},
          onSend: () => sendTaps++,
          onVoiceTap: () => voiceTaps++,
          hintText: 'Message AtomicOS...',
          isReady: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('telegram_mic')), findsOneWidget);
    expect(find.byKey(const ValueKey('primary_send')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('telegram_mic')));
    await tester.pump();
    expect(voiceTaps, 1);

    // 2. Non-empty state: Send button + quiet inline append Mic
    textController.text = 'Follow up with Katy';
    await tester.pumpWidget(
      wrap(
        AppAskComposer(
          textController: textController,
          focusNode: focusNode,
          onChanged: (_) {},
          onSend: () => sendTaps++,
          onVoiceTap: () => voiceTaps++,
          voiceAppendHint: 'Add by voice',
          hintText: 'Message AtomicOS...',
          isReady: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('primary_send')), findsOneWidget);
    expect(find.bySemanticsLabel('Add by voice'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Add by voice'));
    await tester.pump();
    expect(voiceTaps, 2);

    await tester.tap(find.byKey(const ValueKey('primary_send')));
    await tester.pump();
    expect(sendTaps, 1);
  });

  testWidgets('AppAskComposer shows neumorphic VoiceLevelBars, timer, Cancel and Stop while listening', (
    tester,
  ) async {
    final textController = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(() {
      textController.dispose();
      focusNode.dispose();
    });

    var cancels = 0;
    var stops = 0;

    await tester.pumpWidget(
      wrap(
        AppAskComposer(
          textController: textController,
          focusNode: focusNode,
          onChanged: (_) {},
          onSend: () {},
          onVoiceTap: () => stops++,
          onVoiceCancel: () => cancels++,
          voiceCancelLabel: 'Cancel',
          isListening: true,
          voiceLevel: 0.72,
          listeningSeconds: 14,
          maxListeningSeconds: 120,
          hintText: 'Message AtomicOS...',
          isReady: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VoiceLevelBars), findsOneWidget);
    expect(find.text('0:14 / 2:00'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byKey(const ValueKey('voice_stop')), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(cancels, 1);

    await tester.tap(find.byKey(const ValueKey('voice_stop')));
    await tester.pump();
    expect(stops, 1);
  });
}
