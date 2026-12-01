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

  group(StatBar, () {
    Future<void> pumpBars(WidgetTester tester) {
      return tester.pumpApp(
        const Material(
          child: SizedBox(
            width: 400,
            child: Column(
              children: [
                StatBar(label: 'HP', value: 255, color: Colors.amber),
                StatBar(
                  label: 'Attack',
                  value: 255,
                  color: Colors.amber,
                  order: 2,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final fills = find.byKey(const Key('statBar_fill'));

    /// The painted width of the bar of the [index]th stat, with its fill
    /// animation applied.
    double fillWidth(WidgetTester tester, int index) =>
        tester.getRect(fills.at(index)).width;

    /// The width of the bar when full.
    double fullWidth(WidgetTester tester, int index) =>
        tester.getSize(fills.at(index)).width;

    testWidgets('fills from empty to its value', (tester) async {
      await pumpBars(tester);

      expect(fillWidth(tester, 0), 0);

      await tester.pump(AppMotion.statFill ~/ 2);
      expect(fillWidth(tester, 0), greaterThan(0));
      expect(fillWidth(tester, 0), lessThan(fullWidth(tester, 0)));

      await tester.pumpAndSettle();
      expect(fillWidth(tester, 0), fullWidth(tester, 0));
      expect(fillWidth(tester, 1), fullWidth(tester, 1));
    });

    testWidgets('starts order × stagger after the first bar', (tester) async {
      await pumpBars(tester);

      await tester.pump(AppMotion.statFillStagger * 2);
      expect(fillWidth(tester, 0), greaterThan(0));
      expect(fillWidth(tester, 1), 0);

      await tester.pump(AppMotion.statFillStagger);
      expect(fillWidth(tester, 1), greaterThan(0));
    });

    testWidgets('shows and announces the final value from the start', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpBars(tester);

      expect(find.text('255'), findsNWidgets(2));
      expect(
        tester.getSemantics(find.byType(StatBar).first),
        matchesSemantics(label: 'HP', value: '255'),
      );
      semantics.dispose();
    });

    testWidgets('is drawn full with reduce motion', (tester) async {
      reduceMotion(tester);
      await pumpBars(tester);

      expect(fillWidth(tester, 0), fullWidth(tester, 0));
      expect(fillWidth(tester, 1), fullWidth(tester, 1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('turning reduce motion on mid-fill draws the bars full', (
      tester,
    ) async {
      await pumpBars(tester);
      await tester.pump(AppMotion.statFill ~/ 4);
      expect(fillWidth(tester, 0), lessThan(fullWidth(tester, 0)));

      reduceMotion(tester);
      await tester.pump();

      expect(fillWidth(tester, 0), fullWidth(tester, 0));
      expect(fillWidth(tester, 1), fullWidth(tester, 1));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a lower value fills a shorter bar', (tester) async {
      await tester.pumpApp(
        const Material(
          child: SizedBox(
            width: 400,
            child: StatBar(label: 'HP', value: 51, color: Colors.amber),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final track = tester.getSize(
        find.ancestor(of: fills, matching: find.byType(ClipRRect)),
      );
      expect(fillWidth(tester, 0), closeTo(track.width * 51 / 255, 0.01));
    });
  });
}
