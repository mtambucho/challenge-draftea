import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

void main() {
  void reduceMotion(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// Every opacity, scale and slide between [finder] and the root, so a test
  /// can tell whether a widget is still mid-animation.
  bool isAtRest(WidgetTester tester, Finder finder) {
    final transitions = find.ancestor(
      of: finder,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is FadeTransition ||
            widget is ScaleTransition ||
            widget is SlideTransition,
      ),
    );
    return transitions.evaluate().every(
      (element) => switch (element.widget) {
        FadeTransition(:final opacity) => opacity.value == 1,
        ScaleTransition(:final scale) => scale.value == 1,
        SlideTransition(:final position) => position.value == Offset.zero,
        _ => true,
      },
    );
  }

  group(AppMotion, () {
    group('resolve', () {
      Future<Duration> resolve(WidgetTester tester) async {
        late Duration duration;
        await tester.pumpWidget(
          Builder(
            builder: (context) {
              duration = AppMotion.resolve(context, AppMotion.heroTransition);
              return const SizedBox();
            },
          ),
        );
        return duration;
      }

      testWidgets('keeps the duration by default', (tester) async {
        expect(await resolve(tester), AppMotion.heroTransition);
      });

      testWidgets('is zero when the platform disables animations', (
        tester,
      ) async {
        reduceMotion(tester);
        expect(await resolve(tester), Duration.zero);
      });
    });

    group('animationStyle', () {
      testWidgets('is no animation when the platform disables animations', (
        tester,
      ) async {
        reduceMotion(tester);
        late AnimationStyle? style;
        await tester.pumpWidget(
          Builder(
            builder: (context) {
              style = AppMotion.animationStyle(context);
              return const SizedBox();
            },
          ),
        );
        expect(style, AnimationStyle.noAnimation);
      });
    });
  });

  group(ReducedMotionPageTransitionsBuilder, () {
    const page = Key('page');

    Future<void> openPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(key: page),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
    }

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('animates the page on ${platform.name} by default', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await openPage(tester);
        expect(isAtRest(tester, find.byKey(page)), isFalse);
      });

      testWidgets('shows the page at once on ${platform.name} with reduce '
          'motion', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        reduceMotion(tester);
        await openPage(tester);
        expect(isAtRest(tester, find.byKey(page)), isTrue);
        expect(tester.getTopLeft(find.byKey(page)), Offset.zero);
      });

      testWidgets('keeps the ${platform.name} durations of the platform '
          'transition', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await openPage(tester);
        final route = ModalRoute.of(tester.element(find.byKey(page)))!;
        final platformDefault =
            const PageTransitionsTheme().builders[platform]!;
        expect(route.transitionDuration, platformDefault.transitionDuration);
        expect(
          route.reverseTransitionDuration,
          platformDefault.reverseTransitionDuration,
        );
        await tester.pumpAndSettle();
      });
    }
  });

  group(NoticeSnackBar, () {
    Future<void> showNotice(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => NoticeSnackBar.show(
                  context,
                  icon: Icons.dns,
                  color: AppPalette.dark.warning,
                  message: 'notice',
                ),
                child: const Text('show'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
    }

    testWidgets('fades in by default', (tester) async {
      await showNotice(tester);
      expect(isAtRest(tester, find.text('notice')), isFalse);
      await tester.pumpAndSettle();
    });

    testWidgets('appears at once with reduce motion', (tester) async {
      reduceMotion(tester);
      await showNotice(tester);
      expect(isAtRest(tester, find.text('notice')), isTrue);
    });
  });
}
