import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/design_system/design_system.dart';

void main() {
  group(AppPalette, () {
    final palette = AppPalette.dark;

    group('listTint', () {
      test('cycles through the tints by Pokédex number', () {
        final count = palette.listTints.length;

        expect(palette.listTint(1), palette.listTints.first);
        expect(palette.listTint(count), palette.listTints.last);
        expect(palette.listTint(count + 1), palette.listTints.first);
      });

      test('handles the high ids of alternate forms', () {
        // (10001 - 1) % 6 == 4
        expect(palette.listTint(10001), palette.listTints[4]);
      });
    });

    group('typeColorsOf', () {
      test('defines the 18 types of the API', () {
        expect(palette.typeColors, hasLength(18));
      });

      test('uses dark text on every type except dragon', () {
        expect(palette.typeColorsOf('fire').foreground, palette.onAccent);
        expect(
          palette.typeColorsOf('dragon').foreground,
          isNot(palette.onAccent),
        );
      });

      test('falls back to a neutral pair for an unknown type', () {
        expect(palette.typeColorsOf('stellar'), palette.typeFallback);
      });
    });
  });
}
