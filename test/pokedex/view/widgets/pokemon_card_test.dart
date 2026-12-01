import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

import '../../../helpers/helpers.dart';

void main() {
  group(PokemonCard, () {
    // A card at 4 columns, 720 dp wide (`design/source/V2_Card4Col`).
    const width = 163.0;

    Future<void> pumpCard(
      WidgetTester tester,
      PokemonListItem pokemon, {
      double textScale = 1,
    }) {
      return tester.pumpApp(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: PokemonCard(pokemon: pokemon, onTap: () {}),
              ),
            ),
          ),
        ),
      );
    }

    Rect spriteArea(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('pokemonCard_spriteArea')));

    Rect labels(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('pokemonCard_labels')));

    testWidgets('is 163 × 212 with a short name, sprite above the label', (
      tester,
    ) async {
      // The test font draws every glyph as a square, so a short name keeps
      // to one line as a real name does.
      await pumpCard(tester, const PokemonListItem(id: 25, name: 'mew'));

      expect(tester.getSize(find.byType(PokemonCard)), const Size(163, 212));
      expect(spriteArea(tester).bottom, lessThanOrEqualTo(labels(tester).top));
      expect(
        spriteArea(tester).bottom,
        lessThanOrEqualTo(tester.getRect(find.text('#025')).top),
      );
      expect(tester.takeException(), isNull);
    });

    for (final textScale in [1.0, 2.0]) {
      testWidgets('grows instead of overlapping with a long name at text '
          'scale $textScale', (tester) async {
        await pumpCard(
          tester,
          const PokemonListItem(id: 10215, name: 'squawkabilly-yellow-plumage'),
          textScale: textScale,
        );

        final card = tester.getRect(find.byType(PokemonCard));
        final name = tester.getRect(find.text('Squawkabilly-Yellow-Plumage'));
        expect(card.height, greaterThan(PokemonCard.minHeight));
        expect(
          spriteArea(tester).bottom,
          lessThanOrEqualTo(labels(tester).top),
        );
        expect(
          spriteArea(tester).bottom,
          lessThanOrEqualTo(tester.getRect(find.text('#10215')).top),
        );
        expect(name.bottom, lessThanOrEqualTo(card.bottom));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('clips the 2× sprite to its area, so it never paints over '
        'the label', (tester) async {
      await pumpCard(tester, const PokemonListItem(id: 6, name: 'charizard'));

      expect(
        find.descendant(
          of: find.byKey(const Key('pokemonCard_spriteArea')),
          matching: find.byType(ClipRect),
        ),
        findsOneWidget,
      );
    });
  });
}
