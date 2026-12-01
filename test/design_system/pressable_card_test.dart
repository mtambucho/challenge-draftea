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
                return const SizedBox.expand(key: Key('content'));
              },
            ),
          ),
        ),
      );
    }

    final focusRing = find.byKey(const Key('pressableCard_focusRing'));
    final content = find.byKey(const Key('content'));
    const restRect = Rect.fromLTWH(320, 200, 160, 200);

    void reduceMotion(WidgetTester tester) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }

    Future<TestGesture> hover(WidgetTester tester, Offset at) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(at);
      return mouse;
    }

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

    testWidgets('shrinks while pressed and returns on release', (tester) async {
      await pumpCard(tester);
      expect(tester.getRect(content), restRect);

      final press = await tester.startGesture(restRect.center);
      await tester.pump();
      await tester.pump(AppMotion.press);

      final pressed = tester.getRect(content);
      expect(pressed.width, closeTo(160 * AppMotion.pressScale, 0.01));
      expect(pressed.center, restRect.center);

      await press.up();
      await tester.pump();
      expect(tester.getRect(content).width, lessThan(160));
      await tester.pumpAndSettle();
      expect(tester.getRect(content), restRect);
      expect(taps, 1);
    });

    testWidgets('rises while hovered and lowers when the mouse leaves', (
      tester,
    ) async {
      await pumpCard(tester);

      final mouse = await hover(tester, restRect.center);
      await tester.pump();
      await tester.pump(AppMotion.hover ~/ 2);
      final halfway = tester.getRect(content).top;
      expect(halfway, lessThan(restRect.top));
      expect(halfway, greaterThan(restRect.top - AppMotion.hoverLift));

      await tester.pumpAndSettle();
      expect(
        tester.getRect(content),
        restRect.shift(const Offset(0, -AppMotion.hoverLift)),
      );

      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(tester.getRect(content), restRect);
    });

    testWidgets('keeps taking the pointer where it was before rising', (
      tester,
    ) async {
      await pumpCard(tester);

      // Within the bottom strip the lifted card no longer covers.
      await hover(tester, restRect.bottomCenter - const Offset(0, 2));
      await tester.pumpAndSettle();

      expect(lastStates, contains(WidgetState.hovered));
      await tester.tapAt(restRect.bottomCenter - const Offset(0, 2));
      expect(taps, 1);
    });

    testWidgets('stays hovered when pressed at its edge', (tester) async {
      await pumpCard(tester);
      // Within the rim a pressed card no longer covers.
      final edge = restRect.centerRight - const Offset(1, 0);

      final mouse = await hover(tester, edge);
      await tester.pumpAndSettle();
      await mouse.down(edge);
      await tester.pumpAndSettle();

      expect(
        lastStates,
        containsAll([WidgetState.hovered, WidgetState.pressed]),
      );
      await mouse.up();
      expect(taps, 1);
    });

    testWidgets('moves the focus ring with the card', (tester) async {
      await pumpCard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final ringAtRest = tester.getRect(focusRing);

      await hover(tester, restRect.center);
      await tester.pumpAndSettle();

      expect(
        tester.getRect(focusRing),
        ringAtRest.shift(const Offset(0, -AppMotion.hoverLift)),
      );
    });

    testWidgets('changes at once with reduce motion', (tester) async {
      reduceMotion(tester);
      await pumpCard(tester);

      final press = await tester.startGesture(restRect.center);
      await tester.pump();
      expect(
        tester.getRect(content).width,
        closeTo(160 * AppMotion.pressScale, 0.01),
      );

      await press.up();
      await tester.pump();
      expect(tester.getRect(content), restRect);

      await hover(tester, restRect.center);
      await tester.pump();
      expect(
        tester.getRect(content),
        restRect.shift(const Offset(0, -AppMotion.hoverLift)),
      );
    });

    testWidgets('turning reduce motion on mid-hover ends the rise at once', (
      tester,
    ) async {
      await pumpCard(tester);
      await hover(tester, restRect.center);
      await tester.pump();
      await tester.pump(AppMotion.hover ~/ 4);
      expect(
        tester.getRect(content).top,
        greaterThan(restRect.top - AppMotion.hoverLift),
      );

      reduceMotion(tester);
      await tester.pump();

      expect(
        tester.getRect(content),
        restRect.shift(const Offset(0, -AppMotion.hoverLift)),
      );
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
