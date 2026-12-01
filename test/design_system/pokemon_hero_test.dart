import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

void main() {
  group(PokemonHero, () {
    const sprite = Key('sprite');
    const artwork = Key('artwork');
    const spriteRect = Rect.fromLTWH(20, 40, 96, 96);
    const slotRect = Rect.fromLTWH(200, 300, 276, 276);

    /// A list page with the card end at [spriteRect] that pushes a page
    /// with the landing end at [slotRect].
    Future<void> pumpPages(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Builder(
            builder: (context) => Stack(
              children: [
                Positioned.fromRect(
                  rect: spriteRect,
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Stack(
                          children: [
                            Positioned.fromRect(
                              rect: slotRect,
                              child: const PokemonHero(
                                id: 25,
                                landing: true,
                                child: ColoredBox(
                                  key: artwork,
                                  color: Color(0xFF00FF00),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    child: const PokemonHero(
                      id: 25,
                      child: ColoredBox(key: sprite, color: Color(0xFFFF0000)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    test('tags each end with mon-<id>', () {
      expect(PokemonHero.tagFor(25), 'mon-25');
    });

    testWidgets('uses the standard curve of the design', (tester) async {
      await tester.pumpWidget(const PokemonHero(id: 1, child: SizedBox()));
      final hero = tester.widget<Hero>(find.byType(Hero));
      expect(hero.tag, 'mon-1');
      expect(hero.curve, AppMotion.standard);
    });

    testWidgets('flies the card sprite to the slot and lands on the slot '
        'content at once', (tester) async {
      await pumpPages(tester);
      await tester.tap(find.byKey(sprite));
      await tester.pump();
      await tester.pump(AppMotion.heroTransition ~/ 2);

      // Mid-flight the sprite, not the artwork, is what travels.
      final flying = tester.getRect(find.byKey(sprite));
      expect(flying.left, greaterThan(spriteRect.left));
      expect(flying.left, lessThan(slotRect.left));
      expect(flying.width, greaterThan(spriteRect.width));
      expect(flying.width, lessThan(slotRect.width));
      expect(find.byKey(artwork).hitTestable(), findsNothing);

      await tester.pump(AppMotion.heroTransition);
      expect(tester.getRect(find.byKey(artwork)), slotRect);
      expect(find.byKey(sprite), findsNothing);
    });

    testWidgets('flies the card sprite back on pop', (tester) async {
      await pumpPages(tester);
      await tester.tap(find.byKey(sprite));
      await tester.pumpAndSettle();

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(AppMotion.heroTransition ~/ 2);
      final flying = tester.getRect(find.byKey(sprite));
      expect(flying.left, greaterThan(spriteRect.left));
      expect(flying.left, lessThan(slotRect.left));

      await tester.pumpAndSettle();
      expect(tester.getRect(find.byKey(sprite)), spriteRect);
    });

    for (final returning in [false, true]) {
      testWidgets('stops an active ${returning ? 'pop' : 'push'} flight when '
          'reduce motion is enabled', (tester) async {
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await pumpPages(tester);
        await tester.tap(find.byKey(sprite));
        await tester.pump();
        if (returning) {
          await tester.pumpAndSettle();
          tester.state<NavigatorState>(find.byType(Navigator)).pop();
          await tester.pump();
        }
        await tester.pump(AppMotion.heroTransition ~/ 4);
        expect(tester.getRect(find.byKey(sprite)), isNot(spriteRect));

        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        await tester.pump();
        // Both endpoints reappear on this frame and the flying duplicate
        // is gone, without waiting for the route's animation to finish.
        expect(find.byKey(sprite), findsOneWidget);
        expect(tester.getRect(find.byKey(sprite)), spriteRect);
        expect(tester.getRect(find.byKey(artwork)), slotRect);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('does not fly with reduce motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpPages(tester);
      await tester.tap(find.byKey(sprite));
      await tester.pump();
      // Flutter already shortens every route animation to 5 % with reduce
      // motion (21 ms here): look at the first frame of the transition,
      // when a flight would be on its way.
      await tester.pump(const Duration(milliseconds: 8));

      // Nothing travels: each end stays in its place, and the new page is
      // already there.
      expect(
        tester.getRect(find.byKey(sprite, skipOffstage: false)),
        spriteRect,
      );
      expect(tester.getRect(find.byKey(artwork)), slotRect);
    });
  });
}
