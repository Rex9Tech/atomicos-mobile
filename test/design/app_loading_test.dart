import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atomicos_mobile/design/components/app_loading.dart';

void main() {
  tearDown(() {
    AppLoading.reset();
    AppLoading.hideInline();
  });

  testWidgets(
    'AppLoading.builder uses transparent barrier and top progress indicator without modal scrim',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: AppLoading.builder,
          home: const Scaffold(body: Text('Content')),
        ),
      );

      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(AppLoadingOverlay), findsNothing);

      AppLoading.showOverlay();
      await tester.pump();

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(AppLoadingOverlay), findsNothing);

      final barriers = tester.widgetList<ModalBarrier>(
        find.byType(ModalBarrier),
      );
      expect(
        barriers.any(
          (b) => !b.dismissible && b.color == Colors.transparent,
        ),
        isTrue,
      );

      AppLoading.showOverlay('Uploading audio...');
      await tester.pump();

      expect(find.text('Uploading audio...'), findsOneWidget);
      expect(find.byType(AppLoadingOverlay), findsNothing);
    },
  );
}
