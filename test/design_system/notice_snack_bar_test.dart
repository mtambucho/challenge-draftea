import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/design_system/design_system.dart';

void main() {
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

    /// Whether every fade, scale and slide above [finder] has ended.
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

    testWidgets('fades in', (tester) async {
      await showNotice(tester);
      expect(isAtRest(tester, find.text('notice')), isFalse);

      await tester.pumpAndSettle();
      expect(isAtRest(tester, find.text('notice')), isTrue);
    });

    testWidgets('shows its message and icon', (tester) async {
      await showNotice(tester);
      await tester.pumpAndSettle();
      expect(find.text('notice'), findsOneWidget);
      expect(find.byIcon(Icons.dns), findsOneWidget);
    });
  });
}
