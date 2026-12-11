// test/design/app_neumo_surface_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:atomicos_mobile/design/design.dart';

void main() {
  group('AppNeumoSurface & AppNeumoPressable circle centering', () {
    testWidgets('centers glyph label inside circular raised and inset surfaces', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: Design.theme.light,
          home: Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppNeumoSurface(
                    key: const Key('raised_circle'),
                    circle: true,
                    width: 38,
                    height: 38,
                    padding: EdgeInsets.zero,
                    child: const Text('/', key: Key('raised_glyph')),
                  ),
                  AppNeumoSurface(
                    key: const Key('inset_circle'),
                    depth: ENeumoDepth.inset,
                    circle: true,
                    width: 38,
                    height: 38,
                    padding: EdgeInsets.zero,
                    child: const Text('/', key: Key('inset_glyph')),
                  ),
                  AppNeumoPressable(
                    key: const Key('pressable_circle'),
                    circle: true,
                    soft: true,
                    width: 38,
                    height: 38,
                    padding: EdgeInsets.zero,
                    onTap: () {},
                    child: const Text('/', key: Key('pressable_glyph')),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      for (final pair in [
        ('raised_circle', 'raised_glyph'),
        ('inset_circle', 'inset_glyph'),
        ('pressable_circle', 'pressable_glyph'),
      ]) {
        final boxCenter = tester.getCenter(find.byKey(Key(pair.$1)));
        final glyphCenter = tester.getCenter(find.byKey(Key(pair.$2)));
        expect(
          (boxCenter - glyphCenter).distance,
          lessThanOrEqualTo(0.5),
          reason: '${pair.$2} should be centered inside ${pair.$1}',
        );
      }
    });
  });

  group('AppScrollView shadow-safe cross-axis clip', () {
    testWidgets('sets Clip.none on SingleChildScrollView and leaves cross-axis unclipped', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: Design.theme.light,
          home: const Scaffold(
            body: SizedBox(
              width: 300,
              height: 400,
              child: AppScrollView(
                child: SizedBox(height: 600, width: 300),
              ),
            ),
          ),
        ),
      );

      final scsv = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(scsv.clipBehavior, Clip.none);

      final clipRect = tester.widget<ClipRect>(
        find.descendant(
          of: find.byType(ShadowSafeScrollClip),
          matching: find.byWidgetPredicate(
            (widget) => widget is ClipRect && widget.clipper != null,
          ),
        ),
      );
      final clip = clipRect.clipper!.getClip(const Size(300, 400));
      expect(clip.left, lessThan(-100));
      expect(clip.right, greaterThan(400));
      expect(clip.top, 0);
      expect(clip.bottom, 400);
    });

    testWidgets('horizontal AppScrollView leaves vertical shadows unclipped', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: Design.theme.light,
          home: const Scaffold(
            body: SizedBox(
              width: 300,
              height: 120,
              child: AppScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: 600, height: 120),
              ),
            ),
          ),
        ),
      );

      final clipRect = tester.widget<ClipRect>(
        find.descendant(
          of: find.byType(ShadowSafeScrollClip),
          matching: find.byWidgetPredicate(
            (widget) => widget is ClipRect && widget.clipper != null,
          ),
        ),
      );
      final clip = clipRect.clipper!.getClip(const Size(300, 120));
      expect(clip.left, 0);
      expect(clip.right, 300);
      expect(clip.top, lessThan(-100));
      expect(clip.bottom, greaterThan(220));
    });
  });

  group('AppToggle single-source-of-truth neumorphic switch', () {
    testWidgets('renders inset track and toggles state without native Switch', (
      tester,
    ) async {
      var current = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: Design.theme.dark,
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) => AppToggle(
                  value: current,
                  onChanged: (next) => setState(() => current = next),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(Switch), findsNothing);
      expect(find.byType(AppNeumoSurface), findsOneWidget);
      expect(current, isFalse);

      await tester.tap(find.byType(AppToggle));
      await tester.pumpAndSettle();

      expect(current, isTrue);
    });
  });
}
