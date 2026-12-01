import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/data/api/api.dart';
import 'package:pokedex/data/cache/cache.dart';
import 'package:pokedex/data/repository/cache_mapping.dart';
import 'package:pokedex/data/repository/repository.dart';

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
    animatedArtworkUrl: _animated,
  );
}

const _animated = 'https://example.com/scarlet-violet/25.webp';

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
    animatedArtworkUrl: _animated,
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
    await repository.watchPage(offset: offset).drain<void>();
    now = now.add(age);
  }

  Future<void> saveOldDetail(Duration age) async {
    answerDetail(() async => _detailResponse(name: 'old-pikachu'));
    await repository.watchPokemon(25).drain<void>();
    now = now.add(age);
  }

  Future<List<Fetched<PokemonPage>>> page({
    int offset = 0,
    bool forceRefresh = false,
  }) =>
      repository.watchPage(offset: offset, forceRefresh: forceRefresh).toList();

  Future<List<Fetched<PokemonDetail>>> detail() =>
      repository.watchPokemon(25).toList();

  /// Lets the requests and cache writes started by a cancelled stream end.
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 1));

  const fresh = Duration(hours: 23, minutes: 59);
  const expired = Duration(hours: 25);

  final failures = <String, (Object, Matcher)>{
    'no response': (
      const PokemonApiConnectionException('offline'),
      isA<PokemonNoResponseException>(),
    ),
    'a 500': (PokemonApiHttpException(500), isA<PokemonBadResponseException>()),
    'a 429': (PokemonApiHttpException(429), isA<PokemonBadResponseException>()),
    'an invalid response': (
      const PokemonApiFormatException('no results'),
      isA<PokemonBadResponseException>(),
    ),
  };

  group('PokemonRepository cache policy', () {
    group('watchPage', () {
      test('delivers a current saved page once, without using the '
          'network', () async {
        await saveOldPage(fresh);
        answerList(() async => _newResponse);

        expect(await page(), const [Fetched(_oldPage, isFromCache: true)]);
        verify(() => apiClient.getPokemonList(limit: 40, offset: 0))
            .called(1); // Only the call that saved it.
      });

      test('a page saved exactly 24 h ago is expired', () async {
        await saveOldPage(PokemonRepository.cacheTtl);
        answerList(() async => _newResponse);

        expect(await page(), const [
          Fetched(_oldPage, isRevalidating: true),
          Fetched(_newPage),
        ]);
      });

      test('a page saved in the future (clock went back) is expired', () async {
        await saveOldPage(const Duration(hours: -1));
        answerList(() async => _newResponse);

        expect(await page(), const [
          Fetched(_oldPage, isRevalidating: true),
          Fetched(_newPage),
        ]);
      });

      test('delivers an expired page at once, then the valid response, and '
          'saves it', () async {
        await saveOldPage(expired);
        final response = Completer<PokemonListResponse>();
        answerList(() => response.future);
        final results = <Fetched<PokemonPage>>[];

        final done = repository
            .watchPage(offset: 0)
            .listen(results.add)
            .asFuture<void>();
        await pumpEventQueue();

        // The saved page is there before the network answers.
        expect(results, const [Fetched(_oldPage, isRevalidating: true)]);
        response.complete(_newResponse);
        await done;

        expect(results, const [
          Fetched(_oldPage, isRevalidating: true),
          Fetched(_newPage),
        ]);
        final saved = await cache.readPage(0);
        expect(saved!.items.single.name, 'ivysaur');
        expect(saved.fetchedAt, now);
      });

      test('marks only the first of the two results as revalidating and '
          'from the cache', () async {
        await saveOldPage(expired);
        answerList(() async => _newResponse);

        final [saved, updated] = await page();

        expect(saved.isRevalidating, isTrue);
        expect(saved.isFromCache, isTrue);
        expect(saved.isStale, isFalse);
        expect(updated.isRevalidating, isFalse);
        expect(updated.isFromCache, isFalse);
      });

      for (final MapEntry(key: name, value: (failure, matcher))
          in failures.entries) {
        test('delivers the expired page, then the same page marked, after '
            '$name', () async {
          await saveOldPage(expired);
          answerList(() => Future.error(failure));

          final results = await page();

          expect(results, hasLength(2));
          expect(results.first, const Fetched(_oldPage, isRevalidating: true));
          expect(results.last.value, _oldPage);
          expect(results.last.isRevalidating, isFalse);
          expect(results.last.staleBecause, matcher);
          // The last valid data is kept.
          expect((await cache.readPage(0))!.items.single.name, 'bulbasaur');
        });
      }

      test('a 404 on the list does not fall back to saved data', () async {
        await saveOldPage(expired);
        answerList(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          repository.watchPage(offset: 0),
          emitsInOrder(<Object>[
            const Fetched(_oldPage, isRevalidating: true),
            emitsError(isA<PokemonNotFoundException>()),
            emitsDone,
          ]),
        );
      });

      test('the timeout applies to the update of an expired page', () async {
        await saveOldPage(expired);
        answerList(() => Completer<PokemonListResponse>().future);

        final results = await page();

        expect(results.first, const Fetched(_oldPage, isRevalidating: true));
        expect(results.last.value, _oldPage);
        expect(results.last.staleBecause, isA<PokemonNoResponseException>());
      });

      test('a page that arrives after the listener left is still '
          'saved', () async {
        await saveOldPage(expired);
        final response = Completer<PokemonListResponse>();
        answerList(() => response.future);

        expect(
          await repository.watchPage(offset: 0).first,
          const Fetched(_oldPage, isRevalidating: true),
        );
        response.complete(_newResponse);
        await settle();

        expect((await cache.readPage(0))!.items.single.name, 'ivysaur');
      });

      test('without a saved page, delivers the valid response once and '
          'saves it', () async {
        answerList(() async => _newResponse);

        expect(await page(), const [Fetched(_newPage)]);
        expect(await cache.readPage(0), isNotNull);
      });

      test('without a saved page, fails without a result', () async {
        answerList(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        await expectLater(
          repository.watchPage(offset: 0),
          emitsInOrder(<Object>[
            emitsError(isA<PokemonNoResponseException>()),
            emitsDone,
          ]),
        );
      });

      test('a page saved at another offset is not used', () async {
        await saveOldPage(fresh, offset: 40);
        answerList(() async => _newResponse);

        expect(await page(), const [Fetched(_newPage)]);
      });

      test('forceRefresh uses the network for a current page', () async {
        await saveOldPage(fresh);
        answerList(() async => _newResponse);

        expect(await page(forceRefresh: true), const [Fetched(_newPage)]);
        expect((await cache.readPage(0))!.items.single.name, 'ivysaur');
      });

      test('forceRefresh does not deliver an expired page before the '
          'network', () async {
        await saveOldPage(expired);
        answerList(() async => _newResponse);

        expect(await page(forceRefresh: true), const [Fetched(_newPage)]);
      });

      test('a failed forceRefresh delivers only the saved page, '
          'marked', () async {
        await saveOldPage(fresh);
        answerList(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        final results = await page(forceRefresh: true);

        expect(results, hasLength(1));
        expect(results.single.value, _oldPage);
        expect(results.single.staleBecause, isA<PokemonNoResponseException>());
      });

      test('a failed forceRefresh without a saved page fails', () async {
        answerList(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        await expectLater(
          repository.watchPage(offset: 0, forceRefresh: true).first,
          throwsA(isA<PokemonNoResponseException>()),
        );
      });

      test('marks a current saved page as coming from the cache', () async {
        await saveOldPage(fresh);

        final result = (await page()).single;

        expect(result.isFromCache, isTrue);
        expect(result.isStale, isFalse);
        expect(result.isRevalidating, isFalse);
      });

      test('marks a page from the network as not coming from the '
          'cache', () async {
        answerList(() async => _newResponse);

        expect((await page()).single.isFromCache, isFalse);
      });

      test('delivers the remote page when saving it fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readPage(any())).thenAnswer((_) async => null);
        when(() => failing.writePage(any()))
            .thenThrow(const PokemonCacheException('disk full'));
        answerList(() async => _newResponse);

        final results = await build(withCache: failing)
            .watchPage(offset: 0)
            .toList();

        expect(results, const [Fetched(_newPage)]);
      });

      test('uses the network when reading the cache fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readPage(any()))
            .thenThrow(const PokemonCacheException('locked'));
        when(() => failing.writePage(any())).thenAnswer((_) async {});
        answerList(() async => _newResponse);

        final results = await build(withCache: failing)
            .watchPage(offset: 0)
            .toList();

        expect(results, const [Fetched(_newPage)]);
      });
    });

    group('watchPokemon', () {
      test(
        'delivers a current saved detail once, without using the network',
        () async {
          await saveOldDetail(fresh);
          answerDetail(() async => _detailResponse());

          expect(await detail(), [
            Fetched(_detail(name: 'old-pikachu'), isFromCache: true),
          ]);
          verify(() => apiClient.getPokemon(25)).called(1);
        },
      );

      test('saves every displayed field', () async {
        await saveOldDetail(fresh);

        final saved = (await detail()).single.value;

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

      test('delivers an expired detail at once, then the valid response, '
          'and saves it', () async {
        await saveOldDetail(expired);
        answerDetail(() async => _detailResponse());

        expect(await detail(), [
          Fetched(_detail(name: 'old-pikachu'), isRevalidating: true),
          Fetched(_detail()),
        ]);
        now = now.add(const Duration(hours: 1));
        expect(await detail(), [Fetched(_detail(), isFromCache: true)]);
        verify(() => apiClient.getPokemon(25)).called(2);
      });

      for (final MapEntry(key: name, value: (failure, matcher))
          in failures.entries) {
        test('delivers the expired detail, then the same detail marked, '
            'after $name', () async {
          await saveOldDetail(expired);
          answerDetail(() => Future.error(failure));

          final results = await detail();

          expect(results, hasLength(2));
          expect(
            results.first,
            Fetched(_detail(name: 'old-pikachu'), isRevalidating: true),
          );
          expect(results.last.value, _detail(name: 'old-pikachu'));
          expect(results.last.staleBecause, matcher);
          // The last valid data is kept.
          expect(await cache.readDetail(25), isNotNull);
        });
      }

      test('the timeout applies to the update of an expired detail', () async {
        await saveOldDetail(expired);
        answerDetail(() => Completer<PokemonDetailResponse>().future);

        final results = await detail();

        expect(results.last.value, _detail(name: 'old-pikachu'));
        expect(results.last.staleBecause, isA<PokemonNoResponseException>());
      });

      test('uses the network when reading the saved detail fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readDetail(25))
            .thenThrow(const PokemonCacheException('locked'));
        when(() => failing.writeDetail(any())).thenAnswer((_) async {});
        answerDetail(() async => _detailResponse());

        final results = await build(withCache: failing)
            .watchPokemon(25)
            .toList();

        expect(results, [Fetched(_detail())]);
      });

      test('a 404 after an expired detail fails the stream and deletes the '
          'detail', () async {
        await saveOldDetail(expired);
        answerDetail(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          repository.watchPokemon(25),
          emitsInOrder(<Object>[
            Fetched(_detail(name: 'old-pikachu'), isRevalidating: true),
            emitsError(isA<PokemonNotFoundException>()),
            emitsDone,
          ]),
        );
        expect(await cache.readDetail(25), isNull);
      });

      test('a 404 that arrives after the listener left still deletes the '
          'detail, without an unhandled error', () async {
        await saveOldDetail(expired);
        final response = Completer<PokemonDetailResponse>();
        answerDetail(() => response.future);

        await repository.watchPokemon(25).first;
        response.completeError(PokemonApiHttpException(404));
        await settle();

        expect(await cache.readDetail(25), isNull);
      });

      test('a 404 without a saved detail fails with not found', () async {
        answerDetail(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          repository.watchPokemon(25).first,
          throwsA(isA<PokemonNotFoundException>()),
        );
      });

      test('a 404 fails the stream even if deleting the saved detail '
          'fails', () async {
        await saveOldDetail(expired);
        final saved = await cache.readDetail(25);
        final failing = _MockPokemonCache();
        when(() => failing.readDetail(25)).thenAnswer((_) async => saved);
        when(() => failing.deleteDetail(25))
            .thenThrow(const PokemonCacheException('locked'));
        answerDetail(() => Future.error(PokemonApiHttpException(404)));

        await expectLater(
          build(withCache: failing).watchPokemon(25),
          emitsInOrder([
            isA<Fetched<PokemonDetail>>().having(
              (result) => result.isRevalidating,
              'isRevalidating',
              isTrue,
            ),
            emitsError(isA<PokemonNotFoundException>()),
          ]),
        );
        verify(() => failing.deleteDetail(25)).called(1);
      });

      test('without a saved detail, fails without a result', () async {
        answerDetail(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );

        await expectLater(
          repository.watchPokemon(25),
          emitsInOrder(<Object>[
            emitsError(isA<PokemonNoResponseException>()),
            emitsDone,
          ]),
        );
      });

      test('reads a detail saved before the animated artwork existed as '
          'one without it', () async {
        await cache.writeDetail(
          CachedDetail(
            id: 25,
            fields: Map.of(
              CacheMapping.toCachedDetail(_detail(), fetchedAt: now).fields,
            )..remove('animatedArtworkUrl'),
            fetchedAt: now,
          ),
        );

        final saved = (await detail()).single.value;
        expect(saved.name, 'pikachu');
        expect(saved.animatedArtworkUrl, isNull);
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
          repository.watchPokemon(25).first,
          throwsA(isA<PokemonNoResponseException>()),
        );
      });

      group('corrupt saved details', () {
        final validFields = CacheMapping.toCachedDetail(
          _detail(),
          fetchedAt: start,
        ).fields;
        final validStats = [
          for (final name in pokemonStatNames) {'name': name, 'value': 35},
        ];
        final corruptFields = <String, Map<String, Object?>>{
          'empty types': {'types': <String>[]},
          'blank type': {
            'types': ['  '],
          },
          'non-string type': {
            'types': [25],
          },
          'empty stats': {'stats': <Object?>[]},
          'incomplete stats': {'stats': validStats.take(5).toList()},
          'unknown stat': {
            'stats': [
              ...validStats.take(5),
              {'name': 'unknown', 'value': 35},
            ],
          },
          'duplicate stat': {
            'stats': [
              ...validStats,
              {'name': 'hp', 'value': 90},
            ],
          },
          'duplicate replacing a required stat': {
            'stats': [...validStats.take(5), validStats.first],
          },
          'negative stat': {
            'stats': [
              ...validStats.skip(1),
              {'name': 'hp', 'value': -1},
            ],
          },
          'fractional stat': {
            'stats': [
              ...validStats.skip(1),
              {'name': 'hp', 'value': 35.5},
            ],
          },
          'non-map stat': {
            'stats': [35, ...validStats.skip(1)],
          },
          'blank name': {'name': '  '},
          'negative height': {'heightMetres': -0.1},
          'negative weight': {'weightKilograms': -1},
          'non-numeric height': {'heightMetres': '0.4'},
          'blank ability name': {
            'abilities': [
              {'name': ' ', 'isHidden': false},
            ],
          },
          'invalid hidden flag': {
            'abilities': [
              {'name': 'static', 'isHidden': 'false'},
            ],
          },
          'invalid artwork': {'artworkUrl': 25},
        };

        for (final MapEntry(key: name, value: overrides)
            in corruptFields.entries) {
          for (final age in [Duration.zero, expired]) {
            Future<void> saveCorruptDetail() => cache.writeDetail(
              CachedDetail(
                id: 25,
                fields: {...validFields, ...overrides},
                fetchedAt: now.subtract(age),
              ),
            );

            test('$name (age: $age) fetches and saves a valid replacement '
                'without emitting corrupt data', () async {
              await saveCorruptDetail();
              answerDetail(() async => _detailResponse());

              expect(await detail(), [Fetched(_detail())]);
              expect(
                CacheMapping.fromCachedDetail((await cache.readDetail(25))!),
                _detail(),
              );
              verify(() => apiClient.getPokemon(25)).called(1);
            });

            test('$name (age: $age) fails offline without a stale fallback '
                'and can be retried', () async {
              await saveCorruptDetail();
              answerDetail(
                () => Future.error(
                  const PokemonApiConnectionException('offline'),
                ),
              );

              await expectLater(
                repository.watchPokemon(25),
                emitsInOrder(<Object>[
                  emitsError(isA<PokemonNoResponseException>()),
                  emitsDone,
                ]),
              );

              answerDetail(() async => _detailResponse());
              expect(await detail(), [Fetched(_detail())]);
            });
          }
        }
      });

      test('delivers the remote detail when saving it fails', () async {
        final failing = _MockPokemonCache();
        when(() => failing.readDetail(25)).thenAnswer((_) async => null);
        when(() => failing.writeDetail(any()))
            .thenThrow(const PokemonCacheException('disk full'));
        answerDetail(() async => _detailResponse());

        final results = await build(withCache: failing)
            .watchPokemon(25)
            .toList();

        expect(results, [Fetched(_detail())]);
      });
    });

    group('requests in flight for the same entry', () {
      /// Makes the client answer each list request, in the order they
      /// start, with the completer at the same position.
      List<Completer<PokemonListResponse>> pendingLists() {
        final responses = [
          Completer<PokemonListResponse>(),
          Completer<PokemonListResponse>(),
        ];
        var started = 0;
        answerList(() => responses[started++].future);
        return responses;
      }

      List<Completer<PokemonDetailResponse>> pendingDetails() {
        final responses = [
          Completer<PokemonDetailResponse>(),
          Completer<PokemonDetailResponse>(),
        ];
        var started = 0;
        answerDetail(() => responses[started++].future);
        return responses;
      }

      test('a page from an older request is delivered but does not replace '
          'the one a later request saved', () async {
        final older = Completer<PokemonListResponse>();
        final later = Completer<PokemonListResponse>();
        final olderStarted = Completer<void>();
        final laterStarted = Completer<void>();
        var requests = 0;
        answerList(() {
          if (requests++ == 0) {
            olderStarted.complete();
            return older.future;
          }
          laterStarted.complete();
          return later.future;
        });
        final olderResults = page();
        await olderStarted.future;
        final laterResults = page(forceRefresh: true);
        await laterStarted.future;

        later.complete(_newResponse);
        expect(await laterResults, const [Fetched(_newPage)]);
        final refreshedAt = now;
        now = now.add(const Duration(hours: 1));
        older.complete(_oldResponse);

        expect(await olderResults, const [Fetched(_oldPage)]);
        final saved = (await cache.readPage(0))!;
        expect(saved.items.single.name, 'ivysaur');
        expect(saved.hasMore, isFalse);
        expect(saved.fetchedAt, refreshedAt);

        // A new repository must also see the refreshed page offline.
        answerList(
          () => Future.error(const PokemonApiConnectionException('offline')),
        );
        expect(await build().watchPage(offset: 0).toList(), const [
          Fetched(_newPage, isFromCache: true),
        ]);
        verify(() => apiClient.getPokemonList(limit: 40, offset: 0)).called(2);
      });

      test('the page of the later request is the one saved when the '
          'responses arrive in order', () async {
        final [older, later] = pendingLists();
        final olderResults = page();
        await settle();
        final laterResults = page(forceRefresh: true);
        await settle();

        older.complete(_oldResponse);
        await olderResults;
        later.complete(_newResponse);
        await laterResults;

        expect((await cache.readPage(0))!.items.single.name, 'ivysaur');
      });

      test('a page from an older request is saved when the later request '
          'fails', () async {
        final [older, later] = pendingLists();
        final olderResults = page();
        await settle();
        final laterResults = page(forceRefresh: true);
        await settle();

        later.completeError(const PokemonApiConnectionException('offline'));
        await expectLater(
          laterResults,
          throwsA(isA<PokemonNoResponseException>()),
        );
        older.complete(_oldResponse);
        await olderResults;

        expect((await cache.readPage(0))!.items.single.name, 'bulbasaur');
      });

      test('a later request for another page does not stop an older page '
          'from being saved', () async {
        final [older, later] = pendingLists();
        final olderResults = page();
        await settle();
        final laterResults = page(offset: 40);
        await settle();

        later.complete(_newResponse);
        await laterResults;
        older.complete(_oldResponse);
        await olderResults;

        expect((await cache.readPage(0))!.items.single.name, 'bulbasaur');
        expect((await cache.readPage(40))!.items.single.name, 'ivysaur');
      });

      test('a detail from an older request does not replace the one a '
          'later request saved', () async {
        final [older, later] = pendingDetails();
        final olderResults = detail();
        await settle();
        final laterResults = detail();
        await settle();

        later.complete(_detailResponse(name: 'new-pikachu'));
        await laterResults;
        older.complete(_detailResponse(name: 'old-pikachu'));

        expect(await olderResults, [Fetched(_detail(name: 'old-pikachu'))]);
        await settle();
        expect((await cache.readDetail(25))!.fields['name'], 'new-pikachu');
      });

      test('a 404 from an older request does not delete the detail a '
          'later request saved', () async {
        final [older, later] = pendingDetails();
        final olderResults = detail();
        await settle();
        final laterResults = detail();
        await settle();

        later.complete(_detailResponse());
        await laterResults;
        older.completeError(PokemonApiHttpException(404));

        await expectLater(
          olderResults,
          throwsA(isA<PokemonNotFoundException>()),
        );
        expect(await cache.readDetail(25), isNotNull);
      });

      test('a detail from an older request does not restore the one a '
          'later 404 deleted', () async {
        await saveOldDetail(expired);
        final [older, later] = pendingDetails();
        final olderResults = detail();
        await settle();
        final laterResults = detail();
        await settle();

        later.completeError(PokemonApiHttpException(404));
        await expectLater(
          laterResults,
          throwsA(isA<PokemonNotFoundException>()),
        );
        older.complete(_detailResponse());
        await olderResults;

        expect(await cache.readDetail(25), isNull);
      });
    });
  });
}
