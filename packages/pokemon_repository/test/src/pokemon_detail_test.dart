import 'dart:convert';
import 'dart:io';

import 'package:mocktail/mocktail.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_repository/pokemon_repository.dart';
import 'package:test/test.dart';

class _MockClient extends Mock implements PokemonApiClient;

void main() {
  group(PokemonRepository, () {
    group('watchPokemon', () {
      late PokemonApiClient client;
      late PokemonRepository repository;
      setUp(() async {
        client = _MockClient();
        repository = PokemonRepository(
          apiClient: client,
          cache: await PokemonCache.openInMemory(),
        );
      });
      test(
        'maps units, sorted types, six stats, total, artwork and abilities',
        () async {
          final json = jsonDecode(
            File(
              '../pokemon_api_client/test/fixtures/'
              'pokemon_detail_two_types.json',
            ).readAsStringSync(),
          ) as Map<String, dynamic>;
          json['types'] = (json['types'] as List).reversed.toList();
          when(() => client.getPokemon(6))
              .thenAnswer((_) async => PokemonDetailResponse.fromJson(json));
          final detail = (await repository.watchPokemon(6).single).value;
          expect(detail.id, 6);
          expect(detail.name, 'charizard');
          expect(detail.heightMetres, 1.7);
          expect(detail.weightKilograms, 90.5);
          expect(detail.types, ['fire', 'flying']);
          expect(detail.stats.values, [78, 84, 78, 109, 85, 100]);
          expect(detail.totalStats, 534);
          expect(detail.abilities, [
            const PokemonAbility(name: 'blaze', isHidden: false),
            const PokemonAbility(name: 'solar-power', isHidden: true),
          ]);
          expect(detail.artworkUrl, endsWith('/6.png'));
          expect(
            detail.animatedArtworkUrl,
            endsWith('/generation-ix/scarlet-violet/6.webp'),
          );
          expect(detail.imageUrl, endsWith('/other/dream-world/6.svg'));
          expect(
            detail.fallbackImageUrl,
            endsWith('/other/official-artwork/6.png'),
          );
          verify(() => client.getPokemon(6)).called(1);
          expect(() => detail.types.add('water'), throwsUnsupportedError);
          expect(() => detail.stats['hp'] = 0, throwsUnsupportedError);
        },
      );
      test('preserves null artwork', () async {
        final response = PokemonDetailResponse.fromJson(
          jsonDecode(
            File(
              '../pokemon_api_client/test/fixtures/pokemon_detail_no_artwork.json',
            ).readAsStringSync(),
          ),
        );
        when(() => client.getPokemon(10264)).thenAnswer((_) async => response);
        expect(
          (await repository.watchPokemon(10264).single).value.artworkUrl,
          isNull,
        );
      });
      final failures = <(PokemonApiException, Matcher)>[
        (
          const PokemonApiConnectionException('timeout'),
          isA<PokemonNoResponseException>(),
        ),
        (PokemonApiHttpException(404), isA<PokemonNotFoundException>()),
        (PokemonApiHttpException(500), isA<PokemonBadResponseException>()),
        (PokemonApiHttpException(429), isA<PokemonBadResponseException>()),
        (
          const PokemonApiFormatException('invalid'),
          isA<PokemonBadResponseException>(),
        ),
      ];
      for (var i = 0; i < failures.length; i++) {
        test('translates failure $i and preserves its cause', () async {
          final (failure, matcher) = failures[i];
          when(() => client.getPokemon(25)).thenThrow(failure);
          await expectLater(
            repository.watchPokemon(25).first,
            throwsA(
              allOf(
                matcher,
                isA<PokemonRepositoryException>().having(
                  (e) => e.cause,
                  'cause',
                  same(failure),
                ),
              ),
            ),
          );
        });
      }
    });
  });
}
