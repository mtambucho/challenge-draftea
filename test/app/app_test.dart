import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/design_system/design_system.dart';

void main() {
  group(App, () {
    testWidgets('renders the app title from the localizations', (tester) async {
      await tester.pumpWidget(const App());
      await tester.pump();

      expect(find.text('Pokédex'), findsOneWidget);
    });

    testWidgets('exposes the palette through the theme', (tester) async {
      await tester.pumpWidget(const App());
      await tester.pump();

      final context = tester.element(find.byType(Scaffold));

      expect(context.palette, same(AppPalette.dark));
      expect(Theme.of(context).colorScheme.primary, AppPalette.dark.accent);
    });
  });
}
