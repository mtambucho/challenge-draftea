import 'package:mocktail/mocktail.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_repository/pokemon_repository.dart';
import 'package:test/test.dart';

class _MockPokemonApiClient extends Mock implements PokemonApiClient;

void main() {
  group(PokemonRepository, () {
    late PokemonApiClient apiClient;
    late PokemonRepository repository;

    setUp(() async {
      apiClient = _MockPokemonApiClient();
      repository = PokemonRepository(
        apiClient: apiClient,
        cache: await PokemonCache.openInMemory(),
      );
    });

    void answer(Future<PokemonListResponse> Function() response) {
      when(
        () => apiClient.getPokemonList(
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer((_) => response());
    }

    group('watchPage', () {
      test('asks the client for a page of 40 at the given offset', () async {
        answer(() async => const PokemonListResponse(results: [], next: null));

        await repository.watchPage(offset: 80).drain<void>();

        verify(() => apiClient.getPokemonList(limit: 40, offset: 80)).called(1);
      });

      test('maps entries to items and next to hasMore', () async {
        answer(
          () async => const PokemonListResponse(
            results: [
              PokemonListEntry(id: 25, name: 'pikachu'),
              PokemonListEntry(id: 10001, name: 'deoxys-attack'),
            ],
            next: 'https://pokeapi.co/api/v2/pokemon?offset=40&limit=40',
          ),
        );

        final page = (await repository.watchPage(offset: 0).single).value;

        expect(
          page,
          const PokemonPage(
            items: [
              PokemonListItem(id: 25, name: 'pikachu'),
              PokemonListItem(id: 10001, name: 'deoxys-attack'),
            ],
            hasMore: true,
          ),
        );
      });

      test('reports no more pages when next is null', () async {
        answer(
          () async => const PokemonListResponse(
            results: [PokemonListEntry(id: 1, name: 'bulbasaur')],
            next: null,
          ),
        );

        final page = (await repository.watchPage(offset: 1320).single).value;

        expect(page.hasMore, isFalse);
      });

      final translations = <String, (PokemonApiException, Matcher)>{
        'a connection failure into no response': (
          const PokemonApiConnectionException('timeout'),
          isA<PokemonNoResponseException>(),
        ),
        'a 404 into not found': (
          PokemonApiHttpException(404),
          isA<PokemonNotFoundException>(),
        ),
        'a 500 into bad response': (
          PokemonApiHttpException(500),
          isA<PokemonBadResponseException>(),
        ),
        'a 429 into bad response': (
          PokemonApiHttpException(429),
          isA<PokemonBadResponseException>(),
        ),
        'an invalid body into bad response': (
          const PokemonApiFormatException('no results'),
          isA<PokemonBadResponseException>(),
        ),
      };

      for (final MapEntry(key: name, value: (failure, matcher))
          in translations.entries) {
        test('translates $name', () {
          answer(() => Future.error(failure));

          expect(repository.watchPage(offset: 0).first, throwsA(matcher));
        });
      }

      test('keeps the client failure as the cause', () {
        const failure = PokemonApiConnectionException('timeout');
        answer(() => Future.error(failure));

        expect(
          repository.watchPage(offset: 0).first,
          throwsA(
            isA<PokemonRepositoryException>().having(
              (error) => error.cause,
              'cause',
              same(failure),
            ),
          ),
        );
      });
    });
  });

  group(PokemonListItem, () {
    const item = PokemonListItem(id: 10326, name: 'meowstic-female-mega');

    test('builds the SVG image url from the id', () {
      expect(
        item.imageUrl,
        'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/dream-world/10326.svg',
      );
    });

    test('builds the official artwork fallback url from the id', () {
      expect(
        item.fallbackImageUrl,
        'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/10326.png',
      );
    });
  });
}
