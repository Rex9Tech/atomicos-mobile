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
  testWidgets('expands 3 actions on tap and triggers each callback', (
    tester,
  ) async {
    var newAtomCalls = 0;
    var askAtomCalls = 0;
    var searchCalls = 0;

    await tester.pumpWidget(
      _wrap(
        HomeSpeedDial(
          onNewAtom: () => newAtomCalls++,
          onAskAtom: () => askAtomCalls++,
          onSearch: () => searchCalls++,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap the primary FAB to expand
    await tester.tap(find.bySemanticsLabel('Open quick actions'));
    await tester.pumpAndSettle();

    // Tap New Note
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
