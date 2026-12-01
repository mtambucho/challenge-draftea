import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_card.dart';
import 'package:pokedex/pokedex/view/widgets/pokemon_list_image.dart';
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

    Rect imageArea(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('pokemonCard_imageArea')));

    Rect labels(WidgetTester tester) =>
        tester.getRect(find.byKey(const Key('pokemonCard_labels')));

    testWidgets('is 163 × 212 with a short name, image above the label', (
      tester,
    ) async {
      // The test font draws every glyph as a square, so a short name keeps
      // to one line as a real name does.
      await pumpCard(tester, const PokemonListItem(id: 25, name: 'mew'));

      expect(tester.getSize(find.byType(PokemonCard)), const Size(163, 212));
      expect(imageArea(tester).bottom, lessThanOrEqualTo(labels(tester).top));
      expect(
        imageArea(tester).bottom,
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
        expect(imageArea(tester).bottom, lessThanOrEqualTo(labels(tester).top));
        expect(
          imageArea(tester).bottom,
          lessThanOrEqualTo(tester.getRect(find.text('#10215')).top),
        );
        expect(name.bottom, lessThanOrEqualTo(card.bottom));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('rests the image on the number, never over the label', (
      tester,
    ) async {
      await pumpCard(tester, const PokemonListItem(id: 6, name: 'charizard'));

      final image = tester.getRect(find.byType(PokemonListImage));
      final number = tester.getRect(find.text('#006'));
      expect(imageArea(tester).contains(image.topLeft), isTrue);
      expect(image.bottom, lessThanOrEqualTo(number.top));
      // It rests on `#006`, leaving the top of the card to the watermark.
      expect(number.top - image.bottom, lessThan(1));
    });

    testWidgets('in a taller grid row, keeps the image on the number', (
      tester,
    ) async {
      await tester.pumpApp(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 200,
            height: 260,
            child: PokemonCard(
              pokemon: PokemonListItem(id: 6, name: 'charizard'),
              onTap: _noop,
            ),
          ),
        ),
      );

      final image = tester.getRect(find.byType(PokemonListImage));
      final number = tester.getRect(find.text('#006'));
      expect(number.top - image.bottom, lessThan(1));
      expect(image.bottom, lessThanOrEqualTo(number.top));
    });
  });
}

void _noop() {}
