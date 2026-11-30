import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:test/test.dart';

import '../../helpers/fixtures.dart';

void main() {
  group(PokemonListResponse, () {
    group('fromJson', () {
      test('parses a page with a next page', () {
        final page = PokemonListResponse.fromJson(
          fixtureJson('pokemon_list_page.json'),
        );

        expect(page.hasNext, isTrue);
        expect(page.results.map((entry) => (entry.id, entry.name)), [
          (1, 'bulbasaur'),
          (2, 'ivysaur'),
          (3, 'venusaur'),
        ]);
      });

      test('marks the last page when next is null', () {
        final page = PokemonListResponse.fromJson(
          fixtureJson('pokemon_list_last_page.json'),
        );

        expect(page.next, isNull);
        expect(page.hasNext, isFalse);
      });

      test('reads ids above 10000 from the url, not from the position', () {
        final page = PokemonListResponse.fromJson(
          fixtureJson('pokemon_list_last_page.json'),
        );

        expect(page.results.map((entry) => (entry.id, entry.name)), [
          (10324, 'tatsugiri-stretchy-mega'),
          (10325, 'baxcalibur-mega'),
          (10326, 'meowstic-female-mega'),
        ]);
      });

      test('throws a format exception when an item has no url', () {
        expect(
          () => PokemonListResponse.fromJson(
            fixtureJson('pokemon_list_invalid.json'),
          ),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });

      test('throws a format exception when next is missing', () {
        expect(
          () => PokemonListResponse.fromJson(
            fixtureJson('pokemon_list_missing_next.json'),
          ),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });

      test('throws a format exception when results is not a list', () {
        expect(
          () => PokemonListResponse.fromJson({
            'next': null,
            'results': <String, Object?>{},
          }),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });

      test('throws a format exception when next is not a string', () {
        expect(
          () =>
              PokemonListResponse.fromJson({'next': 40, 'results': <Object>[]}),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });

      test('throws a format exception when the body is not an object', () {
        expect(
          () => PokemonListResponse.fromJson(<Object>[]),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });

      test('accepts an empty page past the end of the list', () {
        final page = PokemonListResponse.fromJson({
          'next': null,
          'results': <Object>[],
        });

        expect(page.results, isEmpty);
        expect(page.hasNext, isFalse);
      });
    });
  });

  group(PokemonListEntry, () {
    group('idFromUrl', () {
      test('reads the id with and without a trailing slash', () {
        expect(
          PokemonListEntry.idFromUrl('https://pokeapi.co/api/v2/pokemon/25/'),
          25,
        );
        expect(
          PokemonListEntry.idFromUrl('https://pokeapi.co/api/v2/pokemon/25'),
          25,
        );
      });

      test('throws a format exception for a url without a numeric id', () {
        for (final url in [
          'https://pokeapi.co/api/v2/pokemon/pikachu/',
          'https://pokeapi.co/api/v2/pokemon/0/',
          'https://pokeapi.co/api/v2/type/25/',
          '',
        ]) {
          expect(
            () => PokemonListEntry.idFromUrl(url),
            throwsA(isA<PokemonApiFormatException>()),
            reason: url,
          );
        }
      });
    });
  });
}
