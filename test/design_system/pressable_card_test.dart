import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

import '../helpers/helpers.dart';

void main() {
  group(PressableCard, () {
    late int taps;
    late Set<WidgetState> lastStates;

    setUp(() {
      taps = 0;
      lastStates = {};
    });

    Future<void> pumpCard(WidgetTester tester) {
      return tester.pumpApp(
        Center(
          child: SizedBox(
            width: 160,
            height: 200,
            child: PressableCard(
              semanticLabel: 'Pikachu, number 25',
              onTap: () => taps++,
              builder: (context, states) {
                lastStates = states;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      );
    }

    final focusRing = find.byKey(const Key('pressableCard_focusRing'));

    testWidgets('calls onTap when tapped', (tester) async {
      await pumpCard(tester);

      await tester.tap(find.byType(PressableCard));

      expect(taps, 1);
    });

    testWidgets('takes focus with Tab, shows the ring and opens with Enter', (
      tester,
    ) async {
      await pumpCard(tester);
      expect(focusRing, findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect(lastStates, contains(WidgetState.focused));
      expect(focusRing, findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('opens with Space', (tester) async {
      await pumpCard(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump();

      expect(taps, 1);
    });

    testWidgets('passes the hovered state to the builder', (tester) async {
      await pumpCard(tester);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byType(PressableCard)));
      await tester.pump();

      expect(lastStates, contains(WidgetState.hovered));
    });

    testWidgets('is announced as one button with its label', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpCard(tester);

      expect(
        tester.getSemantics(find.bySemanticsLabel('Pikachu, number 25')),
        matchesSemantics(
          label: 'Pikachu, number 25',
          isButton: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });
  });
}
