import 'dart:convert';

import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:test/test.dart';

import '../../helpers/fixtures.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(fixtureText('pokemon_detail_$name.json'))
        as Map<String, dynamic>;

void main() {
  group(PokemonDetailResponse, () {
    group('fromJson', () {
      test('extracts one type, units, six stats, abilities and artwork', () {
        final detail = PokemonDetailResponse.fromJson(_fixture('one_type'));
        expect(detail.id, 25);
        expect(detail.name, 'pikachu');
        expect(detail.height, 4);
        expect(detail.weight, 60);
        expect(detail.types, ['electric']);
        expect(detail.stats, {
          'hp': 35,
          'attack': 55,
          'defense': 40,
          'special-attack': 50,
          'special-defense': 50,
          'speed': 90,
        });
        expect(detail.abilities.map((a) => (a.name, a.isHidden)), [
          ('static', false),
          ('lightning-rod', true),
        ]);
        expect(detail.artworkUrl, endsWith('/25.png'));
      });
      test('sorts two types by slot and stats in canonical order', () {
        final json = _fixture('two_types');
        json['types'] = (json['types'] as List<dynamic>).reversed.toList();
        json['stats'] = (json['stats'] as List<dynamic>).reversed.toList();
        final detail = PokemonDetailResponse.fromJson(json);
        expect(detail.types, ['fire', 'flying']);
        expect(detail.stats.keys, pokemonStatNames);
      });
      test('keeps a type repeated in the response once', () {
        final json = _fixture('one_type');
        (json['types'] as List<Object?>).add(_at(json, ['types', 0]));
        expect(PokemonDetailResponse.fromJson(json).types, ['electric']);
      });
      test('accepts an artwork URL as it comes, without checking it', () {
        final json = _fixture('one_type');
        _at(json, ['sprites', 'other', 'official-artwork'])['front_default'] =
            'broken';
        expect(PokemonDetailResponse.fromJson(json).artworkUrl, 'broken');
      });
      test('accepts explicitly null artwork from real id 10264', () {
        final detail = PokemonDetailResponse.fromJson(_fixture('no_artwork'));
        expect(detail.id, 10264);
        expect(detail.artworkUrl, isNull);
      });
      group('animated artwork', () {
        Map<String, dynamic> generation(Map<String, dynamic> json) =>
            _at(json, ['sprites', 'versions', 'generation-ix']);

        test('is the Scarlet/Violet model when there is one', () {
          final detail = PokemonDetailResponse.fromJson(_fixture('one_type'));
          expect(
            detail.animatedArtworkUrl,
            endsWith('/generation-ix/scarlet-violet/25.webp'),
          );
        });
        test('falls back to the Legends: Z-A model', () {
          final json = _fixture('one_type');
          generation(json)['scarlet-violet'] = {'front_default': null};
          expect(
            PokemonDetailResponse.fromJson(json).animatedArtworkUrl,
            endsWith('/generation-ix/legends-za/25.webp'),
          );
        });
        test('is null when neither game has one', () {
          final json = _fixture('one_type');
          generation(json)
            ..['scarlet-violet'] = {'front_default': null}
            ..['legends-za'] = {'front_default': null};
          expect(
            PokemonDetailResponse.fromJson(json).animatedArtworkUrl,
            isNull,
          );
        });
        for (final sprites in <String, Object?>{
          'no versions': <String, Object?>{},
          'versions that are not an object': {'versions': 42},
          'a URL that is not a string': {
            'versions': {
              'generation-ix': {
                'scarlet-violet': {'front_default': 42},
              },
            },
          },
        }.entries) {
          test('is null, without rejecting the response, with '
              '${sprites.key}', () {
            final json = _fixture('one_type');
            final kept = _at(json, ['sprites', 'other']);
            json['sprites'] = {
              ...sprites.value! as Map<String, Object?>,
              'other': kept,
            };
            final detail = PokemonDetailResponse.fromJson(json);
            expect(detail.animatedArtworkUrl, isNull);
            expect(detail.artworkUrl, endsWith('/25.png'));
          });
        }
      });
      test('accepts a Pokémon without abilities', () {
        final json = _fixture('one_type')..['abilities'] = <Object?>[];
        expect(PokemonDetailResponse.fromJson(json).abilities, isEmpty);
      });
      test('ignores fields not consumed by the app', () {
        final json = _fixture('one_type')..['moves'] = 42;
        expect(PokemonDetailResponse.fromJson(json).id, 25);
      });
      test('rejects the malformed fixture', () {
        expect(
          () => PokemonDetailResponse.fromJson(_fixture('invalid')),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });
      for (final field in [
        'id',
        'name',
        'height',
        'weight',
        'types',
        'stats',
        'abilities',
        'sprites',
      ]) {
        for (final missing in [true, false]) {
          test('rejects ${missing ? 'missing' : 'null'} $field', () {
            final json = _fixture('one_type');
            if (missing) {
              json.remove(field);
            } else {
              json[field] = null;
            }
            expect(
              () => PokemonDetailResponse.fromJson(json),
              throwsA(isA<PokemonApiFormatException>()),
            );
          });
        }
      }
      final mutations = <String, void Function(Map<String, dynamic>)>{
        'missing artwork key': (j) => _at(j, [
          'sprites',
          'other',
          'official-artwork',
        ]).remove('front_default'),
        'invalid artwork': (j) =>
            _at(j, ['sprites', 'other', 'official-artwork'])['front_default'] =
                5,
        'missing type slot': (j) => _at(j, ['types', 0]).remove('slot'),
        'invalid slot': (j) => _at(j, ['types', 0])['slot'] = 0,
        'missing type name': (j) => _at(j, ['types', 0, 'type']).remove('name'),
        'duplicate stat': (j) =>
            (j['stats'] as List<Object?>)[1] = _at(j, ['stats', 0]),
        'unknown stat': (j) =>
            _at(j, ['stats', 0, 'stat'])['name'] = 'accuracy',
        'negative stat': (j) => _at(j, ['stats', 0])['base_stat'] = -1,
        'missing stat value': (j) => _at(j, ['stats', 0]).remove('base_stat'),
        'missing hidden flag': (j) =>
            _at(j, ['abilities', 0]).remove('is_hidden'),
        'invalid hidden flag': (j) =>
            _at(j, ['abilities', 0])['is_hidden'] = 'true',
        'missing ability name': (j) =>
            _at(j, ['abilities', 0, 'ability']).remove('name'),
        'empty types': (j) => j['types'] = <Object?>[],
        'nonpositive id': (j) => j['id'] = 0,
        'invalid height': (j) => j['height'] = '4',
        'negative weight': (j) => j['weight'] = -1,
      };
      for (final mutation in mutations.entries) {
        test('rejects ${mutation.key}', () {
          final json = _fixture('one_type');
          mutation.value(json);
          expect(
            () => PokemonDetailResponse.fromJson(json),
            throwsA(isA<PokemonApiFormatException>()),
          );
        });
      }
      test('rejects a non-object body', () {
        expect(
          () => PokemonDetailResponse.fromJson([]),
          throwsA(isA<PokemonApiFormatException>()),
        );
      });
    });
  });
}

Map<String, Object?> _at(Object? json, List<Object> path) {
  var value = json;
  for (final segment in path) {
    value = segment is int
        ? (value! as List<Object?>)[segment]
        : (value! as Map<String, Object?>)[segment];
  }
  return value! as Map<String, Object?>;
}
