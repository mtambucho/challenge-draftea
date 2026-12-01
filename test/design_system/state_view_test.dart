import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

import '../helpers/helpers.dart';

void main() {
  group(StateView, () {
    testWidgets('grows to fit a long message when the space left is short', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 500);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpApp(
        Scaffold(
          body: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: SizedBox(height: 200)),
              SliverFillRemaining(
                hasScrollBody: false,
                child: StateView(
                  icon: Icons.cloud_off_rounded,
                  color: Colors.amber,
                  title: 'No signal in the tall grass',
                  message:
                      "You're offline and nothing is saved yet. "
                      "Connect and we'll fetch your Pokédex.",
                  action: (
                    label: 'Retry',
                    icon: Icons.refresh_rounded,
                    onPressed: () {},
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Retry'), 100);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
