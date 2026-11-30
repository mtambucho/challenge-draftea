import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/design_system/design_system.dart';

void main() {
  group(DisplayFormat, () {
    group('pokedexNumber', () {
      test('pads to at least three digits', () {
        expect(DisplayFormat.pokedexNumber(1), '#001');
        expect(DisplayFormat.pokedexNumber(25), '#025');
        expect(DisplayFormat.pokedexNumber(1025), '#1025');
        expect(DisplayFormat.pokedexNumber(10326), '#10326');
      });
    });

    group('name', () {
      test('capitalises a single word', () {
        expect(DisplayFormat.name('pikachu'), 'Pikachu');
      });

      test('capitalises each hyphen-separated part', () {
        expect(DisplayFormat.name('mr-mime'), 'Mr-Mime');
        expect(
          DisplayFormat.name('tatsugiri-stretchy-mega'),
          'Tatsugiri-Stretchy-Mega',
        );
      });

      test('keeps empty parts and an empty name', () {
        expect(DisplayFormat.name(''), '');
        expect(DisplayFormat.name('porygon-z-'), 'Porygon-Z-');
      });
    });
  });
}
