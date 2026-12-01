import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_repository/pokemon_repository.dart';
import 'package:test/test.dart';

class _MockPokemonApiClient extends Mock implements PokemonApiClient;

class _MockPokemonCache extends Mock implements PokemonCache;

const _oldResponse = PokemonListResponse(
  results: [PokemonListEntry(id: 1, name: 'bulbasaur')],
  next: 'https://pokeapi.co/api/v2/pokemon?offset=40&limit=40',
);
const _newResponse = PokemonListResponse(
  results: [PokemonListEntry(id: 2, name: 'ivysaur')],
  next: null,
);
const _oldPage = PokemonPage(
  items: [PokemonListItem(id: 1, name: 'bulbasaur')],
  hasMore: true,
);
const _newPage = PokemonPage(
  items: [PokemonListItem(id: 2, name: 'ivysaur')],
  hasMore: false,
);

PokemonDetailResponse _detailResponse({String name = 'pikachu'}) {
  return PokemonDetailResponse(
    id: 25,
    name: name,
    height: 4,
    // A whole number of kilograms: stored as 6.0.
    weight: 60,
    types: const ['electric'],
    stats: const {
      'hp': 35,
      'attack': 55,
      'defense': 40,
      'special-attack': 50,
      'special-defense': 50,
      'speed': 90,
    },
    abilities: const [
      PokemonAbilityResponse(name: 'static', isHidden: false),
      PokemonAbilityResponse(name: 'lightning-rod', isHidden: true),
    ],
    artworkUrl: null,
  );
}

PokemonDetail _detail({String name = 'pikachu'}) {
  return PokemonDetail(
    id: 25,
    name: name,
    heightMetres: 0.4,
    weightKilograms: 6,
    types: const ['electric'],
    stats: const {
      'hp': 35,
      'attack': 55,
      'defense': 40,
      'special-attack': 50,
      'special-defense': 50,
      'speed': 90,
    },
    abilities: const [
      PokemonAbility(name: 'static', isHidden: false),
      PokemonAbility(name: 'lightning-rod', isHidden: true),
    ],
    artworkUrl: null,
  );
}

void main() {
  late PokemonApiClient apiClient;
  late PokemonCache cache;
  late DateTime now;
  late PokemonRepository repository;

  final start = DateTime.utc(2026, 11, 30, 12);

  PokemonRepository build({PokemonCache? withCache}) => PokemonRepository(
    apiClient: apiClient,
    cache: withCache ?? cache,
    now: () => now,
    networkTimeout: const Duration(milliseconds: 50),
  );

  void answerList(Future<PokemonListResponse> Function() response) {
    when(
      () => apiClient.getPokemonList(
        limit: any(named: 'limit'),
        offset: any(named: 'offset'),
      ),
    ).thenAnswer((_) => response());
  }

  void answerDetail(Future<PokemonDetailResponse> Function() response) {
    when(() => apiClient.getPokemon(25)).thenAnswer((_) => response());
  }

  setUpAll(() {
    registerFallbackValue(
      CachedPage(offset: 0, items: const [], hasMore: false, fetchedAt: start),
    );
    registerFallbackValue(
      CachedDetail(id: 1, fields: const {}, fetchedAt: start),
    );
  });

  setUp(() async {
    apiClient = _MockPokemonApiClient();
    cache = await PokemonCache.openInMemory();
    now = start;
    repository = build();
  });

  tearDown(() => cache.close());

  /// Saves the old page at [offset] through the repository, then moves the
  /// clock by [age].
  Future<void> saveOldPage(Duration age, {int offset = 0}) async {
    answerList(() async => _oldResponse);
    await repository.fetchPage(offset: offset);
    now = now.add(age);
  }

  Future<void> saveOldDetail(Duration age) async {
    answerDetail(() async => _detailResponse(name: 'old-pikachu'));
    await repository.fetchPokemon(25);
    now = now.add(age);
  }

  const fresh = Duration(hours: 23, minutes: 59);
  const expired = Duration(hours: 25);

  group('PokemonRepository cache policy', () {
    group('fetchPage', () {
      test('returns a current saved page without using the network', () async {
        await saveOldPage(fresh);
        answerList(() async => _newResponse);

        final result = await repository.fetchPage(offset: 0);

        expect(result, const Fetched(_oldPage, isFromCache: true));
        verify(() => apiClient.getPokemonList(limit: 40, offset: 0))
            .called(1); // Only the call that saved it.
      });

      test('a page saved exactly 24 h ago is expired', () async {
        await saveOldPage(PokemonRepository.cacheTtl);
        answerList(() async => _newResponse);

        expect(await repository.fetchPage(offset: 0), const Fetched(_newPage));
      });

      test('a page saved in the future (clock went back) is expired', () async {
        await saveOldPage(const Duration(hours: -1));
        answerList(() async => _newResponse);

        expect(await repository.fetchPage(offset: 0), const Fetched(_newPage));
      });

      test('replaces an expired page with a valid response', () async {
        await saveOldPage(expired);
        answerList(() async => _newResponse);

        final result = await repository.fetchPage(offset: 0);

        expect(result, const Fetched(_newPage));
        final saved = await cache.readPage(0);
        expect(saved!.items.single.name, 'ivysaur');
        expect(saved.fetchedAt, now);
      });

      final fallbacks = <String, (Object, Matcher)>{
        'no response': (
          const PokemonApiConnectionException('offline'),
          isA<PokemonNoResponseException>(),
        ),
        'a 500': (
          PokemonApiHttpException(500),
          isA<PokemonBadResponseException>(),
        ),
        'an invalid response': (
          const PokemonApiFormatException('no results'),
          isA<PokemonBadResponseException>(),
        ),
      };
      for (final MapEntry(key: name, value: (failure, matcher))
          in fallbacks.entries) {
        test('returns the expired page, marked, after $name', () async {
          await saveOldPage(expired);
          answerList(() => Future.error(failure));

          final result = await repository.fetchPage(offset: 0);

          expect(result.value, _oldPage);
          expect(result.isStale, isTrue);
          expect(result.staleBecause, matcher);
          // The last valid data is kept.
          expect((await cache.readPage(0))!.items.single.name, 'bulbasaur');
        });
      }

      test('returns the expired page, marked, after a 429', () async {
        await saveOldPage(expired);
        answerList(() => Future.error(PokemonApiHttpException(429)));

        final result = await repository.fetchPage(offset: 0);

        expect(result.value, _oldPage);
        expect(result.staleBecause, isA<PokemonBadResponseException>());
      });

      test('a 404 on the list does not fall back to saved data', () async {
        await saveOldPage(expired);
        answerList(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          repository.fetchPage(offset: 0),
          throwsA(isA<PokemonNotFoundException>()),
        );
      });

      test('a request slower than the timeout is no response', () async {
        await saveOldPage(expired);
        answerList(() => Completer<PokemonListResponse>().future);

        final result = await repository.fetchPage(offset: 0);

        expect(result.value, _oldPage);
        expect(result.staleBecause, isA<PokemonNoResponseException>());
      });

      test('without a saved page, a valid response is returned and '
          'saved', () async {
        answerList(() async => _newResponse);

        expect(await repository.fetchPage(offset: 0), const Fetched(_newPage));
        expect(await cache.readPage(0), isNotNull);
      });

      test('without a saved page, a failure is thrown', () async {
        answerList(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        await expectLater(
          repository.fetchPage(offset: 0),
          throwsA(isA<PokemonNoResponseException>()),
        );
      });

      test('a page saved at another offset is not used', () async {
        await saveOldPage(fresh, offset: 40);
        answerList(() async => _newResponse);

        expect(await repository.fetchPage(offset: 0), const Fetched(_newPage));
      });

      test('forceRefresh uses the network for a current page', () async {
        await saveOldPage(fresh);
        answerList(() async => _newResponse);

        final result = await repository.fetchPage(
          offset: 0,
          forceRefresh: true,
        );

        expect(result, const Fetched(_newPage));
        expect((await cache.readPage(0))!.items.single.name, 'ivysaur');
      });

      test('a failed forceRefresh returns the saved page, marked', () async {
        await saveOldPage(fresh);
        answerList(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        final result = await repository.fetchPage(
          offset: 0,
          forceRefresh: true,
        );

        expect(result.value, _oldPage);
        expect(result.staleBecause, isA<PokemonNoResponseException>());
      });

      test('a failed forceRefresh without a saved page throws', () async {
        answerList(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        await expectLater(
          repository.fetchPage(offset: 0, forceRefresh: true),
          throwsA(isA<PokemonNoResponseException>()),
        );
      });

      test('a request replaced by a newer one does not overwrite what the '
          'newer one saved', () async {
        final first = Completer<PokemonListResponse>();
        final refresh = Completer<PokemonListResponse>();
        final responses = [first, refresh];
        answerList(() => responses.removeAt(0).future);

        final firstLoad = repository.fetchPage(offset: 0);
        final refreshLoad = repository.fetchPage(offset: 0, forceRefresh: true);
        refresh.complete(_newResponse);
        await refreshLoad;
        first.complete(_oldResponse);
        await firstLoad;

        expect((await cache.readPage(0))!.items.single.name, 'ivysaur');
      });

      test('marks a current saved page as coming from the cache', () async {
        await saveOldPage(fresh);

        final result = await repository.fetchPage(offset: 0);

        expect(result.isFromCache, isTrue);
        expect(result.isStale, isFalse);
      });

      test('marks a page from the network as not coming from the '
          'cache', () async {
        answerList(() async => _newResponse);

        expect((await repository.fetchPage(offset: 0)).isFromCache, isFalse);
      });

      test('returns the remote page when saving it fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readPage(any())).thenAnswer((_) async => null);
        when(() => failing.writePage(any()))
            .thenThrow(const PokemonCacheException('disk full'));
        answerList(() async => _newResponse);

        final result = await build(withCache: failing).fetchPage(offset: 0);

        expect(result, const Fetched(_newPage));
      });

      test('uses the network when reading the cache fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readPage(any()))
            .thenThrow(const PokemonCacheException('locked'));
        when(() => failing.writePage(any())).thenAnswer((_) async {});
        answerList(() async => _newResponse);

        final result = await build(withCache: failing).fetchPage(offset: 0);

        expect(result, const Fetched(_newPage));
      });
    });

    group('fetchPokemon', () {
      test(
        'returns a current saved detail without using the network',
        () async {
          await saveOldDetail(fresh);
          answerDetail(() async => _detailResponse());

          final result = await repository.fetchPokemon(25);

          expect(
            result,
            Fetched(_detail(name: 'old-pikachu'), isFromCache: true),
          );
          verify(() => apiClient.getPokemon(25)).called(1);
        },
      );

      test('saves every displayed field', () async {
        await saveOldDetail(fresh);

        final saved = (await repository.fetchPokemon(25)).value;

        expect(saved, _detail(name: 'old-pikachu'));
        expect(saved.stats.keys, [
          'hp',
          'attack',
          'defense',
          'special-attack',
          'special-defense',
          'speed',
        ]);
      });

      test('replaces an expired detail with a valid response', () async {
        await saveOldDetail(expired);
        answerDetail(() async => _detailResponse());

        expect(await repository.fetchPokemon(25), Fetched(_detail()));
        now = now.add(const Duration(hours: 1));
        expect(
          await repository.fetchPokemon(25),
          Fetched(_detail(), isFromCache: true),
        );
        verify(() => apiClient.getPokemon(25)).called(2);
      });

      test('returns the expired detail, marked, after no response', () async {
        await saveOldDetail(expired);
        answerDetail(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        final result = await repository.fetchPokemon(25);

        expect(result.value, _detail(name: 'old-pikachu'));
        expect(result.staleBecause, isA<PokemonNoResponseException>());
      });

      test('returns the expired detail after an invalid response and keeps '
          'it', () async {
        await saveOldDetail(expired);
        answerDetail(
          () => Future.error(const PokemonApiFormatException('no stats')),
        );

        final result = await repository.fetchPokemon(25);

        expect(result.staleBecause, isA<PokemonBadResponseException>());
        expect(await cache.readDetail(25), isNotNull);
      });

      test('returns the expired detail, marked, after a 500', () async {
        await saveOldDetail(expired);
        answerDetail(() => Future.error(PokemonApiHttpException(500)));

        final result = await repository.fetchPokemon(25);

        expect(result.value, _detail(name: 'old-pikachu'));
        expect(result.staleBecause, isA<PokemonBadResponseException>());
      });

      test('returns the expired detail, marked, after a 429', () async {
        await saveOldDetail(expired);
        answerDetail(() => Future.error(PokemonApiHttpException(429)));

        final result = await repository.fetchPokemon(25);

        expect(result.value, _detail(name: 'old-pikachu'));
        expect(result.staleBecause, isA<PokemonBadResponseException>());
      });

      test('uses the network when reading the saved detail fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readDetail(25))
            .thenThrow(const PokemonCacheException('locked'));
        when(() => failing.writeDetail(any())).thenAnswer((_) async {});
        answerDetail(() async => _detailResponse());

        final result = await build(withCache: failing).fetchPokemon(25);

        expect(result, Fetched(_detail()));
      });

      test('a 404 wins over the saved detail and deletes it', () async {
        await saveOldDetail(expired);
        answerDetail(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          repository.fetchPokemon(25),
          throwsA(isA<PokemonNotFoundException>()),
        );
        expect(await cache.readDetail(25), isNull);
      });

      test('a 404 without a saved detail throws not found', () async {
        answerDetail(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          repository.fetchPokemon(25),
          throwsA(isA<PokemonNotFoundException>()),
        );
      });

      test('a 404 is thrown even if deleting the saved detail fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readDetail(25)).thenAnswer(
          (_) async => CachedDetail(id: 25, fields: const {}, fetchedAt: start),
        );
        when(() => failing.deleteDetail(25))
            .thenThrow(const PokemonCacheException('locked'));
        answerDetail(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          build(withCache: failing).fetchPokemon(25),
          throwsA(isA<PokemonNotFoundException>()),
        );
        verify(() => failing.deleteDetail(25)).called(1);
      });

      test('without a saved detail, a failure is thrown', () async {
        answerDetail(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        await expectLater(
          repository.fetchPokemon(25),
          throwsA(isA<PokemonNoResponseException>()),
        );
      });

      test('a saved detail with unexpected fields is treated as '
          'missing', () async {
        await cache.writeDetail(
          CachedDetail(
            id: 25,
            fields: const {'name': 'pikachu', 'stats': 'broken'},
            fetchedAt: now,
          ),
        );
        answerDetail(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        await expectLater(
          repository.fetchPokemon(25),
          throwsA(isA<PokemonNoResponseException>()),
        );
      });

      test('a request replaced by a newer one does not bring back a deleted '
          'detail', () async {
        await saveOldDetail(expired);
        final first = Completer<PokemonDetailResponse>();
        final second = Completer<PokemonDetailResponse>();
        final responses = [first, second];
        when(() => apiClient.getPokemon(25))
            .thenAnswer((_) => responses.removeAt(0).future);

        final firstLoad = repository.fetchPokemon(25);
        final secondLoad = repository.fetchPokemon(25);
        second.completeError(PokemonApiHttpException(404));
        await expectLater(secondLoad, throwsA(isA<PokemonNotFoundException>()));
        first.complete(_detailResponse());
        await firstLoad;

        expect(await cache.readDetail(25), isNull);
      });

      test('returns the remote detail when saving it fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readDetail(25)).thenAnswer((_) async => null);
        when(() => failing.writeDetail(any()))
            .thenThrow(const PokemonCacheException('disk full'));
        answerDetail(() async => _detailResponse());

        final result = await build(withCache: failing).fetchPokemon(25);

        expect(result, Fetched(_detail()));
      });
    });
  });
}
