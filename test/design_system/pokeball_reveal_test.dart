import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

import '../helpers/helpers.dart';

void main() {
  group(PokeballReveal, () {
    const pokemon = Key('pokemon');
    final ball = find.byKey(const Key('pokeballReveal_ball'));
    final light = find.byKey(const Key('pokeballReveal_light'));

    Widget reveal({required bool ready}) => Center(
      child: PokeballReveal(
        size: 276,
        child: ready
            ? const ColoredBox(key: pokemon, color: Colors.blue)
            : null,
      ),
    );

    void reduceMotion(WidgetTester tester) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    Offset ballCentre(WidgetTester tester) => tester.getCenter(
      find.descendant(of: ball, matching: find.byType(Image)).first,
    );

    double opacityOf(WidgetTester tester, Finder finder) => tester
        .widgetList<FadeTransition>(
          find.ancestor(of: finder, matching: find.byType(FadeTransition)),
        )
        .fold(1, (value, fade) => value * fade.opacity.value);

    double scaleOf(WidgetTester tester, Finder finder) => tester
        .widgetList<ScaleTransition>(
          find.ancestor(of: finder, matching: find.byType(ScaleTransition)),
        )
        .fold(1, (value, scale) => value * scale.scale.value);

    testWidgets('the Pokéball waits, shifting from side to side only', (
      tester,
    ) async {
      await tester.pumpApp(reveal(ready: false));
      final rest = ballCentre(tester);
      await tester.pump(AppMotion.pokeballWobble * 0.15);
      final shifted = ballCentre(tester);
      expect(shifted.dx, isNot(rest.dx));
      expect(shifted.dy, rest.dy);
      expect(find.byType(RotationTransition), findsNothing);
      expect(find.byKey(pokemon), findsNothing);
    });

    testWidgets('opens with a flash when the Pokémon is ready, and the '
        'Pokémon grows out of it', (tester) async {
      await tester.pumpApp(reveal(ready: false));
      await tester.pump(AppMotion.pokeballMinWait);
      await tester.pumpApp(reveal(ready: true));
      await tester.pump(AppMotion.pokeballOpen * 0.2);

      // The halves part: each moves away from the seam.
      final halves = find.descendant(of: ball, matching: find.byType(Image));
      expect(halves, findsNWidgets(2));
      expect(
        tester.getCenter(halves.first).dy,
        lessThan(tester.getCenter(halves.last).dy),
      );
      expect(light, findsOneWidget);

      await tester.pump(AppMotion.pokeballOpen * 0.3);
      expect(scaleOf(tester, find.byKey(pokemon)), lessThan(1));
      expect(opacityOf(tester, find.byKey(pokemon)), greaterThan(0));

      // Nothing repeats once the Pokémon is out, so it settles.
      await tester.pumpAndSettle();
      expect(ball, findsNothing);
      expect(light, findsNothing);
      expect(scaleOf(tester, find.byKey(pokemon)), 1);
      expect(opacityOf(tester, find.byKey(pokemon)), 1);
    });

    testWidgets('the Pokémon comes out as a white silhouette that fades', (
      tester,
    ) async {
      final silhouette = find.byKey(const Key('pokeballReveal_silhouette'));
      await tester.pumpApp(reveal(ready: true));
      await tester.pump(AppMotion.pokeballMinWait);
      await tester.pump(AppMotion.pokeballOpen * 0.3);
      expect(tester.widget<FadeTransition>(silhouette).opacity.value, 1);
      await tester.pump(AppMotion.pokeballOpen * 0.3);
      expect(
        tester.widget<FadeTransition>(silhouette).opacity.value,
        lessThan(1),
      );
      await tester.pumpAndSettle();
      expect(silhouette, findsNothing);
    });

    testWidgets('a placeholder comes out without a silhouette', (tester) async {
      await tester.pumpApp(
        const PokeballReveal(
          size: 276,
          silhouette: false,
          child: Text('Artwork unavailable'),
        ),
      );
      await tester.pump(AppMotion.pokeballMinWait);
      await tester.pump(AppMotion.pokeballOpen * 0.3);
      expect(find.byKey(const Key('pokeballReveal_silhouette')), findsNothing);
      expect(find.text('Artwork unavailable'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('waits a moment before opening, even when the Pokémon is '
        'ready from the start', (tester) async {
      await tester.pumpApp(reveal(ready: true));
      await tester.pump(AppMotion.pokeballMinWait * 0.9);
      expect(ball, findsOneWidget);
      expect(light, findsNothing);
      expect(find.byKey(pokemon), findsNothing);

      await tester.pump(AppMotion.pokeballMinWait * 0.1);
      await tester.pump(AppMotion.pokeballOpen * 0.2);
      expect(light, findsOneWidget);
      await tester.pumpAndSettle();
      expect(ball, findsNothing);
      expect(opacityOf(tester, find.byKey(pokemon)), 1);
    });

    testWidgets('starts the wait when the page transition ends', (
      tester,
    ) async {
      final route = MaterialPageRoute<void>(
        builder: (_) => reveal(ready: true),
      );
      await tester.pumpApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(route),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();

      // The transition runs; the Pokéball waits through all of it.
      while (!route.animation!.isCompleted) {
        expect(find.byKey(pokemon), findsNothing);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(AppMotion.pokeballMinWait * 0.9);
      expect(ball, findsOneWidget);
      expect(find.byKey(pokemon), findsNothing);

      await tester.pump(AppMotion.pokeballMinWait * 0.1);
      await tester.pump(AppMotion.pokeballOpen * 0.2);
      expect(light, findsOneWidget);
      await tester.pumpAndSettle();
      expect(opacityOf(tester, find.byKey(pokemon)), 1);
    });

    testWidgets('with reduce motion the Pokéball stands still and the '
        'Pokémon appears at once, without light', (tester) async {
      reduceMotion(tester);
      await tester.pumpApp(reveal(ready: false));
      final rest = ballCentre(tester);
      await tester.pump(AppMotion.pokeballWobble * 0.15);
      expect(ballCentre(tester), rest);

      await tester.pumpApp(reveal(ready: true));
      await tester.pump();
      expect(ball, findsNothing);
      expect(light, findsNothing);
      expect(scaleOf(tester, find.byKey(pokemon)), 1);
      expect(opacityOf(tester, find.byKey(pokemon)), 1);
    });

    testWidgets('jumps to the end when reduce motion turns on mid-opening', (
      tester,
    ) async {
      await tester.pumpApp(reveal(ready: false));
      await tester.pump(AppMotion.pokeballMinWait);
      await tester.pumpApp(reveal(ready: true));
      await tester.pump(AppMotion.pokeballOpen * 0.2);
      expect(light, findsOneWidget);

      reduceMotion(tester);
      await tester.pump();
      expect(ball, findsNothing);
      expect(light, findsNothing);
      expect(opacityOf(tester, find.byKey(pokemon)), 1);
    });

    testWidgets('with reduce motion turned on during the wait, the Pokémon '
        'appears at once', (tester) async {
      await tester.pumpApp(reveal(ready: true));
      await tester.pump(AppMotion.pokeballMinWait * 0.5);
      expect(find.byKey(pokemon), findsNothing);

      reduceMotion(tester);
      await tester.pump();
      expect(ball, findsNothing);
      expect(light, findsNothing);
      expect(opacityOf(tester, find.byKey(pokemon)), 1);
    });

    Future<MaterialPageRoute<void>> push(WidgetTester tester) async {
      final route = MaterialPageRoute<void>(
        builder: (_) => reveal(ready: true),
      );
      await tester.pumpApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(route),
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      return route;
    }

    testWidgets('a page closed during its transition leaves nothing behind', (
      tester,
    ) async {
      final route = await push(tester);
      await tester.pump(const Duration(milliseconds: 50));
      route.navigator!.pop();
      await tester.pumpAndSettle();

      expect(ball, findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('does not open while its page is leaving', (tester) async {
      final route = await push(tester);
      while (!route.animation!.isCompleted) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(AppMotion.pokeballMinWait * 0.5);
      route.navigator!.pop();
      await tester.pump(AppMotion.pokeballMinWait * 0.6);

      expect(light, findsNothing);
      expect(find.byKey(pokemon), findsNothing);
      await tester.pumpAndSettle();
      expect(ball, findsNothing);
    });
  });
}
