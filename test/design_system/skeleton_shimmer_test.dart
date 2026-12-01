import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

import '../helpers/helpers.dart';

void main() {
  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  const boxes = Column(
    children: [
      SkeletonBox(width: 120, height: 16, radius: 8),
      SkeletonBox(width: 80, height: 16, radius: 8),
    ],
  );

  Future<void> pumpBoxes(WidgetTester tester, {bool show = true}) {
    return tester.pumpApp(Center(child: show ? boxes : const SizedBox()));
  }

  SkeletonShimmerScope? shimmerOf(WidgetTester tester, Finder finder) {
    return tester.renderObject<RenderSkeletonShimmer>(finder).shimmer;
  }

  final paintFinder = find.byType(SkeletonShimmerPaint);

  group(SkeletonShimmer, () {
    testWidgets('runs one shared animation while skeletons are on screen', (
      tester,
    ) async {
      await pumpBoxes(tester);

      final first = shimmerOf(tester, paintFinder.first);
      final second = shimmerOf(tester, paintFinder.last);
      expect(first, isNotNull);
      expect(second, same(first));
      expect(first!.animation.isAnimating, isTrue);

      final before = first.animation.value;
      await tester.pump(AppMotion.shimmer ~/ 4);
      expect(first.animation.value, isNot(before));
    });

    testWidgets('repeats, so a loading state never settles', (tester) async {
      await pumpBoxes(tester);

      await expectLater(
        () => tester.pumpAndSettle(
          const Duration(milliseconds: 100),
          EnginePhase.sendSemanticsUpdate,
          AppMotion.shimmer * 3,
        ),
        throwsA(isA<FlutterError>()),
      );
    });

    testWidgets('stops when the last skeleton leaves the screen', (
      tester,
    ) async {
      await pumpBoxes(tester);
      final shimmer = shimmerOf(tester, paintFinder.first)!;

      await pumpBoxes(tester, show: false);

      expect(shimmer.animation.isAnimating, isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets('paints the band over each block', (tester) async {
      await pumpBoxes(tester);
      await tester.pump(AppMotion.shimmer ~/ 2);

      expect(
        paintFinder.first,
        paints
          ..rrect()
          ..rrect(),
      );
    });
  });

  group(SkeletonBox, () {
    testWidgets('is static with reduce motion', (tester) async {
      reduceMotion(tester);
      await pumpBoxes(tester);

      expect(shimmerOf(tester, paintFinder.first), isNull);
      expect(paintFinder.first, paints..rrect());
      expect(
        paintFinder.first,
        isNot(
          paints
            ..rrect()
            ..rrect(),
        ),
      );
      // Nothing ticks, so the screen settles.
      await tester.pumpAndSettle();
    });

    testWidgets('is static without a shimmer above', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Center(child: boxes),
        ),
      );

      expect(shimmerOf(tester, paintFinder.first), isNull);
      await tester.pumpAndSettle();
    });

    testWidgets('keeps its size and the block colour', (tester) async {
      await pumpBoxes(tester);

      expect(tester.getSize(paintFinder.first), const Size(120, 16));
      expect(paintFinder.first, paints..rrect(color: AppPalette.dark.surface2));
    });
  });
}
