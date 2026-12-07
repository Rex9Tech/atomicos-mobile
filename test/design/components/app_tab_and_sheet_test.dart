// test/design/components/app_tab_and_sheet_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atomicos_mobile/design/design.dart';

void main() {
  testWidgets('AppTabBar highlights only the active tab and notifies changes', (
    tester,
  ) async {
    var selected = 'upcoming';

    await tester.pumpWidget(
      MaterialApp(
        theme: Design.theme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return AppTabBar<String>(
                value: selected,
                onChanged: (next) => setState(() => selected = next),
                items: const [
                  AppTabItem(value: 'upcoming', label: 'Upcoming'),
                  AppTabItem(value: 'previous', label: 'Previous'),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final upcomingText = tester.widget<Text>(find.text('Upcoming'));
    final previousText = tester.widget<Text>(find.text('Previous'));
    expect(upcomingText.style?.fontWeight, FontWeight.w700);
    expect(previousText.style?.fontWeight, FontWeight.w500);
    expect(
      upcomingText.style?.color,
      Design.theme.light.colorScheme.primary,
    );
    expect(
      previousText.style?.color,
      Design.theme.light.colorScheme.onSurfaceVariant,
    );

    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();

    final upcomingAfter = tester.widget<Text>(find.text('Upcoming'));
    final previousAfter = tester.widget<Text>(find.text('Previous'));
    expect(upcomingAfter.style?.fontWeight, FontWeight.w500);
    expect(previousAfter.style?.fontWeight, FontWeight.w700);
    expect(
      previousAfter.style?.color,
      Design.theme.light.colorScheme.primary,
    );
  });

  testWidgets('AppBottomSheet renders flush container with clamping scrollable child', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: Design.theme.light,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: AppBottomSheet(
              maxHeightFraction: 0.5,
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Notifications'),
                  ),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      physics: const ClampingScrollPhysics(),
                      itemCount: 20,
                      itemBuilder: (context, index) => ListTile(
                        title: Text('Notification $index'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppHandleBar), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Notification 0'), findsOneWidget);
  });
}
