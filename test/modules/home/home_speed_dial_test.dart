// test/modules/home/home_speed_dial_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:atomicos_mobile/locales/app_translations.dart';
import 'package:atomicos_mobile/modules/home/widgets/home_speed_dial.dart';

Widget _wrap(Widget child) {
  return GetMaterialApp(
    translations: AppTranslations(),
    locale: const Locale('en', 'US'),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('expands 4 actions on tap, supports long-press voice command, and triggers callbacks', (
    tester,
  ) async {
    var newAtomCalls = 0;
    var askAtomCalls = 0;
    var searchCalls = 0;
    var voiceCalls = 0;

    await tester.pumpWidget(
      _wrap(
        HomeSpeedDial(
          onNewAtom: () => newAtomCalls++,
          onAskAtom: () => askAtomCalls++,
          onSearch: () => searchCalls++,
          onVoiceCommand: () => voiceCalls++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Long-press the primary FAB to invoke Voice Command immediately
    await tester.longPress(find.bySemanticsLabel('Open quick actions'));
    await tester.pumpAndSettle();
    expect(voiceCalls, 1);

    // Tap the primary FAB to expand
    await tester.tap(find.bySemanticsLabel('Open quick actions'));
    await tester.pumpAndSettle();

    // Tap Voice Command in expanded Speed Dial
    await tester.tap(find.text('Voice Command'));
    await tester.pumpAndSettle();
    expect(voiceCalls, 2);

    // Re-open and tap New Note
    await tester.tap(find.bySemanticsLabel('Open quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Note'));
    await tester.pumpAndSettle();
    expect(newAtomCalls, 1);

    // Re-open and tap Ask AtomicOS
    await tester.tap(find.bySemanticsLabel('Open quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ask AtomicOS'));
    await tester.pumpAndSettle();
    expect(askAtomCalls, 1);

    // Re-open and tap Search
    await tester.tap(find.bySemanticsLabel('Open quick actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(searchCalls, 1);
  });
}
