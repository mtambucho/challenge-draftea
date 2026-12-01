import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokedex/pokedex/pokedex.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

class _MockPokemonRepository extends Mock implements PokemonRepository;

class _MockNetworkStatus extends Mock implements NetworkStatus;

List<PokemonListItem> _items(int from, int count) => [
  for (var id = from; id < from + count; id++)
    PokemonListItem(id: id, name: 'pokemon-$id'),
];

final _page0 = PokemonPage(items: _items(1, 40), hasMore: true);
final _page1 = PokemonPage(items: _items(41, 40), hasMore: true);
final _lastPage = PokemonPage(items: _items(81, 10), hasMore: false);

PokedexState _loaded(
  List<PokemonListItem> items, {
  int nextOffset = 40,
  bool hasMore = true,
}) {
  return PokedexState(
    status: PokedexStatus.success,
    items: items,
    nextOffset: nextOffset,
    hasMore: hasMore,
  );
}

void main() {
  group(PokedexCubit, () {
    late PokemonRepository repository;
    late NetworkStatus networkStatus;

    setUp(() {
      repository = _MockPokemonRepository();
      networkStatus = _MockNetworkStatus();
      when(() => networkStatus.isOffline()).thenAnswer((_) async => false);
    });

    void answerPage(
      int offset,
      Future<PokemonPage> Function() answer, {
      bool forceRefresh = false,
    }) {
      when(
        () => repository.watchPage(offset: offset, forceRefresh: forceRefresh),
      ).thenAnswer((_) => Stream.fromFuture(answer().then(Fetched.new)));
    }

    void answerAnyPage(Future<PokemonPage> Function() answer) {
      when(
        () => repository.watchPage(
          offset: any(named: 'offset'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) => Stream.fromFuture(answer().then(Fetched.new)));
    }

    PokedexCubit build() => PokedexCubit(
      repository: repository,
      classifier: FailureClassifier(networkStatus: networkStatus),
    );

    test('starts in the initial state', () {
      expect(build().state, const PokedexState());
    });

    group('load', () {
      blocTest<PokedexCubit, PokedexState>(
        'emits loading and then the first page',
        setUp: () => answerPage(0, () async => _page0),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          _loaded(_page0.items),
        ],
        verify: (_) => verify(() => repository.watchPage(offset: 0)).called(1),
      );

      blocTest<PokedexCubit, PokedexState>(
        'emits the empty state when the first page has no items',
        setUp: () => answerPage(
          0,
          () async => const PokemonPage(items: [], hasMore: false),
        ),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          _loaded(const [], hasMore: false),
        ],
        verify: (cubit) => expect(cubit.state.isEmpty, isTrue),
      );

      blocTest<PokedexCubit, PokedexState>(
        'emits a no-response failure when nothing answered',
        setUp: () => answerPage(
          0,
          () => Future.error(const PokemonNoResponseException()),
        ),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          const PokedexState(
            status: PokedexStatus.failure,
            failure: NoResponseFailure(),
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'emits a server failure and reports it when the failure is not a '
        'repository error',
        setUp: () => answerPage(0, () => Future.error(StateError('bug'))),
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          const PokedexState(
            status: PokedexStatus.failure,
            failure: ServerFailure(),
          ),
        ],
        errors: () => [isA<StateError>()],
      );

      for (final error in const [
        PokemonBadResponseException(),
        PokemonNotFoundException(),
      ]) {
        blocTest<PokedexCubit, PokedexState>(
          'emits a bad-response failure on ${error.runtimeType}',
          setUp: () => answerPage(0, () => Future.error(error)),
          build: build,
          act: (cubit) => cubit.load(),
          expect: () => [
            const PokedexState(status: PokedexStatus.loading),
            const PokedexState(
              status: PokedexStatus.failure,
              failure: ServerFailure(),
            ),
          ],
        );
      }

      blocTest<PokedexCubit, PokedexState>(
        'does nothing when the list is already loaded',
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.load(),
        expect: () => const <PokedexState>[],
        verify: (_) => verifyNever(
          () => repository.watchPage(offset: any(named: 'offset')),
        ),
      );

      blocTest<PokedexCubit, PokedexState>(
        'drops repeated ids inside a page',
        setUp: () => answerPage(
          0,
          () async => PokemonPage(
            items: [..._items(1, 3), ..._items(2, 1)],
            hasMore: true,
          ),
        ),
        build: build,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => [_loaded(_items(1, 3))],
      );
    });

    group('loadMore', () {
      blocTest<PokedexCubit, PokedexState>(
        'ends in a next-page failure when the failure is not a repository '
        'error',
        setUp: () => answerPage(40, () => Future.error(StateError('bug'))),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.loadMore(),
        expect: () => [
          _loaded(_page0.items)
              .copyWith(nextPageStatus: PokedexNextPageStatus.loading),
          _loaded(_page0.items).copyWith(
            nextPageStatus: PokedexNextPageStatus.failure,
            nextPageFailure: () => const ServerFailure(),
          ),
        ],
        errors: () => [isA<StateError>()],
      );

      blocTest<PokedexCubit, PokedexState>(
        'appends the next page and advances the offset',
        setUp: () => answerPage(40, () async => _page1),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.loadMore(),
        expect: () => [
          _loaded(_page0.items)
              .copyWith(nextPageStatus: PokedexNextPageStatus.loading),
          _loaded([..._page0.items, ..._page1.items], nextOffset: 80),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'reaches the end only when the server says there is no next page',
        setUp: () => answerPage(80, () async => _lastPage),
        build: build,
        seed: () => _loaded(_items(1, 80), nextOffset: 80),
        act: (cubit) async {
          await cubit.loadMore();
          await cubit.loadMore();
        },
        skip: 1,
        expect: () => [
          _loaded(
            [..._items(1, 80), ..._lastPage.items],
            nextOffset: 120,
            hasMore: false,
          ),
        ],
        verify: (_) {
          verify(() => repository.watchPage(offset: 80)).called(1);
          verifyNever(() => repository.watchPage(offset: 120));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'does not end the list when a page arrives empty but has a next one',
        setUp: () => answerPage(
          40,
          () async => const PokemonPage(items: [], hasMore: true),
        ),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [_loaded(_page0.items, nextOffset: 80)],
      );

      blocTest<PokedexCubit, PokedexState>(
        'does not add items whose id is already in the list',
        setUp: () => answerPage(
          40,
          () async => PokemonPage(items: _items(39, 4), hasMore: true),
        ),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [_loaded(_items(1, 42), nextOffset: 80)],
      );

      blocTest<PokedexCubit, PokedexState>(
        'never has two page requests at a time',
        setUp: () {
          final completer = Completer<PokemonPage>();
          answerPage(40, () => completer.future);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) {
          unawaited(cubit.loadMore());
          unawaited(cubit.loadMore());
          unawaited(cubit.loadMore());
        },
        verify: (_) => verify(() => repository.watchPage(offset: 40)).called(1),
      );

      blocTest<PokedexCubit, PokedexState>(
        'keeps the items and the offset when the next page fails',
        setUp: () => answerPage(
          40,
          () => Future.error(const PokemonNoResponseException()),
        ),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [
          _loaded(_page0.items).copyWith(
            nextPageStatus: PokedexNextPageStatus.failure,
            nextPageFailure: () => const NoResponseFailure(),
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'waits for retry after a next-page failure',
        build: build,
        seed: () => _loaded(_page0.items).copyWith(
          nextPageStatus: PokedexNextPageStatus.failure,
          nextPageFailure: () => const ServerFailure(),
        ),
        act: (cubit) => cubit.loadMore(),
        expect: () => const <PokedexState>[],
        verify: (_) => verifyNever(
          () => repository.watchPage(offset: any(named: 'offset')),
        ),
      );

      blocTest<PokedexCubit, PokedexState>(
        'does nothing before the first page is loaded',
        build: build,
        seed: () => const PokedexState(status: PokedexStatus.loading),
        act: (cubit) => cubit.loadMore(),
        expect: () => const <PokedexState>[],
      );
    });

    group('retry', () {
      blocTest<PokedexCubit, PokedexState>(
        'reloads the first page after a first-page failure',
        setUp: () => answerPage(0, () async => _page0),
        build: build,
        seed: () => const PokedexState(
          status: PokedexStatus.failure,
          failure: NoResponseFailure(),
        ),
        act: (cubit) => cubit.retry(),
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          _loaded(_page0.items),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'asks again for the same offset after a next-page failure',
        setUp: () {
          var calls = 0;
          answerPage(40, () async {
            calls++;
            if (calls == 1) throw const PokemonBadResponseException();
            return _page1;
          });
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          await cubit.loadMore();
          await cubit.retry();
        },
        expect: () => [
          _loaded(_page0.items)
              .copyWith(nextPageStatus: PokedexNextPageStatus.loading),
          _loaded(_page0.items).copyWith(
            nextPageStatus: PokedexNextPageStatus.failure,
            nextPageFailure: () => const ServerFailure(),
          ),
          _loaded(_page0.items)
              .copyWith(nextPageStatus: PokedexNextPageStatus.loading),
          _loaded([..._page0.items, ..._page1.items], nextOffset: 80),
        ],
        verify: (_) {
          verify(() => repository.watchPage(offset: 40)).called(2);
          verifyNever(() => repository.watchPage(offset: 80));
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'does nothing when nothing failed',
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.retry(),
        expect: () => const <PokedexState>[],
      );
    });

    group('refresh', () {
      final refreshed = PokemonPage(items: _items(1, 40), hasMore: true);

      blocTest<PokedexCubit, PokedexState>(
        'keeps the list while refreshing and then replaces it with page one',
        setUp: () => answerPage(0, () async => refreshed, forceRefresh: true),
        build: build,
        seed: () => _loaded(_items(1, 80), nextOffset: 80),
        act: (cubit) => cubit.refresh(),
        expect: () => [
          _loaded(_items(1, 80), nextOffset: 80).copyWith(isRefreshing: true),
          _loaded(refreshed.items),
        ],
        verify: (_) =>
            verify(() => repository.watchPage(offset: 0, forceRefresh: true))
                .called(1),
      );

      blocTest<PokedexCubit, PokedexState>(
        'keeps the visible list and reports the failure when it fails',
        setUp: () => answerPage(
          0,
          () => Future.error(const PokemonNoResponseException()),
          forceRefresh: true,
        ),
        build: build,
        seed: () => _loaded(_items(1, 80), nextOffset: 80),
        act: (cubit) => cubit.refresh(),
        expect: () => [
          _loaded(_items(1, 80), nextOffset: 80).copyWith(isRefreshing: true),
          _loaded(
            _items(1, 80),
            nextOffset: 80,
          ).copyWith(refreshFailure: () => const NoResponseFailure()),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'keeps the list and reports a server failure when the failure is '
        'not a repository error',
        setUp: () => answerPage(
          0,
          () => Future.error(StateError('bug')),
          forceRefresh: true,
        ),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.refresh(),
        expect: () => [
          _loaded(_page0.items).copyWith(isRefreshing: true),
          _loaded(_page0.items)
              .copyWith(refreshFailure: () => const ServerFailure()),
        ],
        errors: () => [isA<StateError>()],
      );

      blocTest<PokedexCubit, PokedexState>(
        'clears the previous refresh failure when a new one starts',
        setUp: () => answerPage(0, () async => refreshed, forceRefresh: true),
        build: build,
        seed: () =>
            _loaded(_page0.items)
                .copyWith(refreshFailure: () => const ServerFailure()),
        act: (cubit) => cubit.refresh(),
        expect: () => [
          _loaded(_page0.items).copyWith(isRefreshing: true),
          _loaded(refreshed.items),
        ],
      );

      late Completer<PokemonPage> nextPage;
      blocTest<PokedexCubit, PokedexState>(
        'drops the response of a next-page load that was in flight',
        setUp: () {
          nextPage = Completer();
          answerPage(40, () => nextPage.future);
          answerPage(0, () async => refreshed, forceRefresh: true);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await cubit.refresh();
          nextPage.complete(_page1);
          await Future<void>.delayed(Duration.zero);
        },
        expect: () => [
          _loaded(_page0.items)
              .copyWith(nextPageStatus: PokedexNextPageStatus.loading),
          _loaded(_page0.items).copyWith(isRefreshing: true),
          _loaded(refreshed.items),
        ],
        verify: (cubit) => expect(cubit.state.items, refreshed.items),
      );

      late Completer<PokemonPage> nextPageFailing;
      blocTest<PokedexCubit, PokedexState>(
        'drops the error of a next-page load that was in flight',
        setUp: () {
          nextPageFailing = Completer();
          answerPage(40, () => nextPageFailing.future);
          answerPage(0, () async => refreshed, forceRefresh: true);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await cubit.refresh();
          nextPageFailing.completeError(const PokemonNoResponseException());
          await Future<void>.delayed(Duration.zero);
        },
        skip: 2,
        expect: () => [_loaded(refreshed.items)],
      );

      late Completer<PokemonPage> refreshPage;
      blocTest<PokedexCubit, PokedexState>(
        'ignores load more while refreshing, without queueing it',
        setUp: () {
          refreshPage = Completer();
          answerPage(0, () => refreshPage.future, forceRefresh: true);
          answerPage(40, () async => _page1);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          final refreshing = cubit.refresh();
          await cubit.loadMore();
          refreshPage.complete(refreshed);
          await refreshing;
        },
        expect: () => [
          _loaded(_page0.items).copyWith(isRefreshing: true),
          _loaded(refreshed.items),
        ],
        verify: (_) => verifyNever(() => repository.watchPage(offset: 40)),
      );

      late Completer<PokemonPage> slowFirstLoad;
      blocTest<PokedexCubit, PokedexState>(
        'without a list, restarts the first load and drops the old one',
        setUp: () {
          slowFirstLoad = Completer();
          answerPage(0, () => slowFirstLoad.future);
          answerPage(0, () async => refreshed, forceRefresh: true);
        },
        build: build,
        act: (cubit) async {
          unawaited(cubit.load());
          await cubit.refresh();
          slowFirstLoad.complete(_lastPage);
          await Future<void>.delayed(Duration.zero);
        },
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          const PokedexState(status: PokedexStatus.loading, isRefreshing: true),
          _loaded(refreshed.items),
        ],
      );

      for (final seed in [
        const PokedexState(status: PokedexStatus.loading),
        const PokedexState(
          status: PokedexStatus.failure,
          failure: NoResponseFailure(),
        ),
      ]) {
        blocTest<PokedexCubit, PokedexState>(
          'without a list (${seed.status.name}), ignores repeated refreshes',
          setUp: () {
            final completer = Completer<PokemonPage>();
            answerAnyPage(() => completer.future);
          },
          build: build,
          seed: () => seed,
          act: (cubit) {
            unawaited(cubit.refresh());
            unawaited(cubit.refresh());
            unawaited(cubit.refresh());
          },
          expect: () => [
            const PokedexState(
              status: PokedexStatus.loading,
              isRefreshing: true,
            ),
          ],
          verify: (_) =>
              verify(() => repository.watchPage(offset: 0, forceRefresh: true))
                  .called(1),
        );
      }

      blocTest<PokedexCubit, PokedexState>(
        'is ignored while another refresh is in flight',
        setUp: () {
          final completer = Completer<PokemonPage>();
          answerAnyPage(() => completer.future);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) {
          unawaited(cubit.refresh());
          unawaited(cubit.refresh());
        },
        verify: (_) =>
            verify(() => repository.watchPage(offset: 0, forceRefresh: true))
                .called(1),
      );
    });

    group('expired saved pages', () {
      /// The page at [offset] is delivered at once as expired saved data
      /// ([saved]); its update is added later to the returned controller.
      StreamController<Fetched<PokemonPage>> answerRevalidating(
        int offset,
        PokemonPage saved,
      ) {
        final results = StreamController<Fetched<PokemonPage>>()
          ..add(Fetched(saved, isRevalidating: true));
        when(() => repository.watchPage(offset: offset))
            .thenAnswer((_) => results.stream);
        return results;
      }

      Future<void> settle() => Future<void>.delayed(Duration.zero);

      List<PokemonListItem> renamed(List<PokemonListItem> items) => [
        for (final item in items)
          PokemonListItem(id: item.id, name: 'new-${item.name}'),
      ];

      late StreamController<Fetched<PokemonPage>> firstPage;
      blocTest<PokedexCubit, PokedexState>(
        'shows an expired first page at once and then replaces it with the '
        'fresh one',
        setUp: () => firstPage = answerRevalidating(0, _page0),
        build: build,
        act: (cubit) async {
          unawaited(cubit.load());
          await settle();
          firstPage.add(
            Fetched(PokemonPage(items: renamed(_page0.items), hasMore: false)),
          );
          await settle();
        },
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          // Shown before the update arrives, without a notice.
          _loaded(_page0.items),
          _loaded(renamed(_page0.items), hasMore: false),
        ],
      );

      late StreamController<Fetched<PokemonPage>> secondPage;
      blocTest<PokedexCubit, PokedexState>(
        'appends an expired next page at once, allows the next one before '
        'its update, and then replaces only its items',
        setUp: () {
          secondPage = answerRevalidating(40, _page1);
          answerPage(80, () async => _lastPage);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await settle();
          await cubit.loadMore();
          secondPage.add(
            Fetched(PokemonPage(items: renamed(_page1.items), hasMore: true)),
          );
          await settle();
        },
        expect: () => [
          _loaded(_page0.items)
              .copyWith(nextPageStatus: PokedexNextPageStatus.loading),
          _loaded([..._page0.items, ..._page1.items], nextOffset: 80),
          _loaded(
            [..._page0.items, ..._page1.items],
            nextOffset: 80,
          ).copyWith(nextPageStatus: PokedexNextPageStatus.loading),
          _loaded(
            [..._page0.items, ..._page1.items, ..._lastPage.items],
            nextOffset: 120,
            hasMore: false,
          ),
          // The update of a page that is no longer the last one does not
          // change the end of the list.
          _loaded(
            [..._page0.items, ...renamed(_page1.items), ..._lastPage.items],
            nextOffset: 120,
            hasMore: false,
          ),
        ],
        verify: (_) {
          verify(() => repository.watchPage(offset: 40)).called(1);
          verify(() => repository.watchPage(offset: 80)).called(1);
        },
      );

      late StreamController<Fetched<PokemonPage>> firstOfTwo;
      late StreamController<Fetched<PokemonPage>> secondOfTwo;
      blocTest<PokedexCubit, PokedexState>(
        'keeps each page in its place when an earlier page changes size',
        setUp: () {
          firstOfTwo = answerRevalidating(0, _page0);
          secondOfTwo = answerRevalidating(40, _page1);
        },
        build: build,
        act: (cubit) async {
          unawaited(cubit.load());
          await settle();
          unawaited(cubit.loadMore());
          await settle();
          firstOfTwo.add(
            Fetched(PokemonPage(items: _items(1, 30), hasMore: true)),
          );
          await settle();
          secondOfTwo.add(
            Fetched(PokemonPage(items: renamed(_page1.items), hasMore: true)),
          );
          await settle();
        },
        verify: (cubit) => expect(cubit.state.items, [
          ..._items(1, 30),
          ...renamed(_page1.items),
        ]),
      );

      late StreamController<Fetched<PokemonPage>> overlapping;
      blocTest<PokedexCubit, PokedexState>(
        'drops the ids of a fresh page that are elsewhere in the list',
        setUp: () {
          overlapping = answerRevalidating(40, _page1);
          answerPage(80, () async => _lastPage);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await settle();
          await cubit.loadMore();
          overlapping.add(
            Fetched(
              PokemonPage(
                items: [
                  ..._items(1, 5),
                  ..._items(41, 20),
                  ..._items(85, 1),
                  ..._items(200, 1),
                  ..._items(41, 1),
                ],
                hasMore: true,
              ),
            ),
          );
          await settle();
        },
        verify: (cubit) {
          expect(cubit.state.items, [
            ..._page0.items,
            ..._items(41, 20),
            ..._items(200, 1),
            ..._lastPage.items,
          ]);
          final ids = cubit.state.items.map((item) => item.id);
          expect(ids.toSet(), hasLength(ids.length));
        },
      );

      for (final (offline, expected) in [
        (true, SavedDataNotice.offline),
        (false, SavedDataNotice.couldNotUpdate),
      ]) {
        late StreamController<Fetched<PokemonPage>> failing;
        blocTest<PokedexCubit, PokedexState>(
          'keeps an expired next page and sets the ${expected.name} notice '
          'when its update fails',
          setUp: () {
            when(() => networkStatus.isOffline())
                .thenAnswer((_) async => offline);
            failing = answerRevalidating(40, _page1);
          },
          build: build,
          seed: () => _loaded(_page0.items),
          act: (cubit) async {
            unawaited(cubit.loadMore());
            await settle();
            failing.add(
              Fetched(_page1, staleBecause: const PokemonNoResponseException()),
            );
            await settle();
          },
          skip: 2,
          expect: () => [
            _loaded([
              ..._page0.items,
              ..._page1.items,
            ], nextOffset: 80).copyWith(savedData: () => expected),
          ],
        );
      }

      late StreamController<Fetched<PokemonPage>> staleFirst;
      blocTest<PokedexCubit, PokedexState>(
        'keeps an expired first page and sets the notice when its update '
        'fails',
        setUp: () => staleFirst = answerRevalidating(0, _page0),
        build: build,
        act: (cubit) async {
          unawaited(cubit.load());
          await settle();
          staleFirst.add(
            Fetched(_page0, staleBecause: const PokemonBadResponseException()),
          );
          await settle();
        },
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          _loaded(_page0.items),
          _loaded(_page0.items)
              .copyWith(savedData: () => SavedDataNotice.couldNotUpdate),
        ],
      );

      late StreamController<Fetched<PokemonPage>> afterOffline;
      blocTest<PokedexCubit, PokedexState>(
        'a fresh update turns the offline notice into could not update',
        setUp: () => afterOffline = answerRevalidating(40, _page1),
        build: build,
        seed: () =>
            _loaded(_page0.items)
                .copyWith(savedData: () => SavedDataNotice.offline),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await settle();
          afterOffline.add(Fetched(_page1));
          await settle();
        },
        verify: (cubit) =>
            expect(cubit.state.savedData, SavedDataNotice.couldNotUpdate),
      );

      for (final (name, error) in <(String, Object)>[
        ('a repository error', const PokemonNotFoundException()),
        ('an undeclared error', StateError('bug')),
      ]) {
        late StreamController<Fetched<PokemonPage>> erroring;
        blocTest<PokedexCubit, PokedexState>(
          'keeps an expired page and sets the notice when its update fails '
          'with $name',
          setUp: () => erroring = answerRevalidating(40, _page1),
          build: build,
          seed: () => _loaded(_page0.items),
          act: (cubit) async {
            unawaited(cubit.loadMore());
            await settle();
            erroring.addError(error);
            await settle();
          },
          skip: 2,
          expect: () => [
            _loaded(
              [..._page0.items, ..._page1.items],
              nextOffset: 80,
            ).copyWith(savedData: () => SavedDataNotice.couldNotUpdate),
          ],
          errors: () => [if (error is StateError) isA<StateError>()],
        );
      }

      late StreamController<Fetched<PokemonPage>> beforeRefresh;
      final refreshed = PokemonPage(items: _items(1, 40), hasMore: true);
      blocTest<PokedexCubit, PokedexState>(
        'a refresh cancels a pending update and ignores it',
        setUp: () {
          beforeRefresh = answerRevalidating(40, _page1);
          answerPage(0, () async => refreshed, forceRefresh: true);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await settle();
          await cubit.refresh();
          expect(beforeRefresh.hasListener, isFalse);
          beforeRefresh.add(
            Fetched(PokemonPage(items: renamed(_page1.items), hasMore: false)),
          );
          await settle();
        },
        skip: 2,
        expect: () => [
          _loaded([
            ..._page0.items,
            ..._page1.items,
          ], nextOffset: 80).copyWith(isRefreshing: true),
          _loaded(refreshed.items),
        ],
      );

      late StreamController<Fetched<PokemonPage>> cancelledByRefresh;
      blocTest<PokedexCubit, PokedexState>(
        'a failed refresh that cancelled a pending update shows the notice',
        setUp: () {
          cancelledByRefresh = answerRevalidating(40, _page1);
          answerPage(
            0,
            () => Future.error(const PokemonNoResponseException()),
            forceRefresh: true,
          );
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await settle();
          await cubit.refresh();
          expect(cancelledByRefresh.hasListener, isFalse);
        },
        verify: (cubit) {
          expect(cubit.state.items, [..._page0.items, ..._page1.items]);
          expect(cubit.state.refreshFailure, const NoResponseFailure());
          expect(cubit.state.savedData, SavedDataNotice.couldNotUpdate);
        },
      );

      blocTest<PokedexCubit, PokedexState>(
        'a failed refresh with no pending update adds no notice',
        setUp: () => answerPage(
          0,
          () => Future.error(const PokemonNoResponseException()),
          forceRefresh: true,
        ),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.refresh(),
        verify: (cubit) {
          expect(cubit.state.refreshFailure, const NoResponseFailure());
          expect(cubit.state.savedData, isNull);
        },
      );

      late StreamController<Fetched<PokemonPage>> endsTheList;
      blocTest<PokedexCubit, PokedexState>(
        'an update that ends the list clears a failed next page',
        setUp: () {
          endsTheList = answerRevalidating(0, _page0);
          answerPage(
            40,
            () => Future.error(const PokemonNoResponseException()),
          );
        },
        build: build,
        act: (cubit) async {
          unawaited(cubit.load());
          await settle();
          await cubit.loadMore();
          expect(cubit.state.nextPageStatus, PokedexNextPageStatus.failure);
          endsTheList.add(
            Fetched(PokemonPage(items: _page0.items, hasMore: false)),
          );
          await settle();
        },
        verify: (cubit) {
          expect(cubit.state.hasMore, isFalse);
          expect(cubit.state.nextPageStatus, PokedexNextPageStatus.idle);
          expect(cubit.state.nextPageFailure, isNull);
        },
      );

      late StreamController<Fetched<PokemonPage>> classifying;
      late Completer<bool> offlineAnswer;
      blocTest<PokedexCubit, PokedexState>(
        'a refresh while a failed update is classified drops its notice',
        setUp: () {
          offlineAnswer = Completer<bool>();
          when(() => networkStatus.isOffline())
              .thenAnswer((_) => offlineAnswer.future);
          classifying = answerRevalidating(40, _page1);
          answerPage(0, () async => refreshed, forceRefresh: true);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          unawaited(cubit.loadMore());
          await settle();
          classifying.add(
            Fetched(_page1, staleBecause: const PokemonNoResponseException()),
          );
          await settle();
          await cubit.refresh();
          offlineAnswer.complete(true);
          await settle();
        },
        verify: (cubit) => expect(cubit.state, _loaded(refreshed.items)),
      );

      test('closing cancels a pending update', () async {
        final results = answerRevalidating(0, _page0);
        final cubit = build();
        unawaited(cubit.load());
        await settle();

        await cubit.close();

        expect(results.hasListener, isFalse);
        expect(cubit.state, _loaded(_page0.items));
      });
    });

    group('network state and saved data', () {
      void answerStale(
        int offset,
        PokemonPage page,
        PokemonRepositoryException reason,
      ) {
        when(
          () => repository.watchPage(offset: offset),
        ).thenAnswer((_) => Stream.value(Fetched(page, staleBecause: reason)));
      }

      void systemOffline() =>
          when(() => networkStatus.isOffline()).thenAnswer((_) async => true);

      blocTest<PokedexCubit, PokedexState>(
        'reports offline when no response came and the system reports no '
        'network',
        setUp: () {
          systemOffline();
          answerPage(0, () => Future.error(const PokemonNoResponseException()));
        },
        build: build,
        act: (cubit) => cubit.load(),
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          const PokedexState(
            status: PokedexStatus.failure,
            failure: OfflineFailure(),
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'does not ask the network state after a server error',
        setUp: () {
          systemOffline();
          answerPage(
            0,
            () => Future.error(const PokemonBadResponseException()),
          );
        },
        build: build,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => [
          const PokedexState(
            status: PokedexStatus.failure,
            failure: ServerFailure(),
          ),
        ],
        verify: (_) => verifyNever(() => networkStatus.isOffline()),
      );

      for (final (reason, offline, expected)
          in <(PokemonRepositoryException, bool, SavedDataNotice)>[
            (const PokemonNoResponseException(), true, SavedDataNotice.offline),
            (
              const PokemonNoResponseException(),
              false,
              SavedDataNotice.couldNotUpdate,
            ),
            (
              const PokemonBadResponseException(),
              true,
              SavedDataNotice.couldNotUpdate,
            ),
          ]) {
        blocTest<PokedexCubit, PokedexState>(
          'marks a saved first page as ${expected.name} after '
          '${reason.runtimeType} (system offline: $offline)',
          setUp: () {
            when(() => networkStatus.isOffline())
                .thenAnswer((_) async => offline);
            answerStale(0, _page0, reason);
          },
          build: build,
          act: (cubit) => cubit.load(),
          skip: 1,
          expect: () => [
            _loaded(_page0.items).copyWith(savedData: () => expected),
          ],
        );
      }

      blocTest<PokedexCubit, PokedexState>(
        'reports offline at the bottom when the next page gets no response',
        setUp: () {
          systemOffline();
          answerPage(
            40,
            () => Future.error(const PokemonNoResponseException()),
          );
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [
          _loaded(_page0.items).copyWith(
            nextPageStatus: PokedexNextPageStatus.failure,
            nextPageFailure: () => const OfflineFailure(),
          ),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a saved next page sets the notice',
        setUp: () =>
            answerStale(40, _page1, const PokemonBadResponseException()),
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [
          _loaded(
            [..._page0.items, ..._page1.items],
            nextOffset: 80,
          ).copyWith(savedData: () => SavedDataNotice.couldNotUpdate),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a current next page keeps the notice of the pages above',
        setUp: () => answerPage(40, () async => _page1),
        build: build,
        seed: () =>
            _loaded(_page0.items)
                .copyWith(savedData: () => SavedDataNotice.couldNotUpdate),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [
          _loaded(
            [..._page0.items, ..._page1.items],
            nextOffset: 80,
          ).copyWith(savedData: () => SavedDataNotice.couldNotUpdate),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a current page from the cache keeps the offline notice',
        setUp: () => when(
          () => repository.watchPage(offset: 40),
        ).thenAnswer((_) => Stream.value(Fetched(_page1, isFromCache: true))),
        build: build,
        seed: () =>
            _loaded(_page0.items)
                .copyWith(savedData: () => SavedDataNotice.offline),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [
          _loaded([
            ..._page0.items,
            ..._page1.items,
          ], nextOffset: 80).copyWith(savedData: () => SavedDataNotice.offline),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a page from the network turns offline into could not update',
        setUp: () => answerPage(40, () async => _page1),
        build: build,
        seed: () =>
            _loaded(_page0.items)
                .copyWith(savedData: () => SavedDataNotice.offline),
        act: (cubit) => cubit.loadMore(),
        skip: 1,
        expect: () => [
          _loaded(
            [..._page0.items, ..._page1.items],
            nextOffset: 80,
          ).copyWith(savedData: () => SavedDataNotice.couldNotUpdate),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a refresh that gets saved data keeps the list and reports the '
        'failure',
        setUp: () {
          systemOffline();
          when(
            () => repository.watchPage(offset: 0, forceRefresh: true),
          ).thenAnswer(
            (_) => Stream.value(
              Fetched(_page0, staleBecause: const PokemonNoResponseException()),
            ),
          );
        },
        build: build,
        seed: () => _loaded([..._page0.items, ..._page1.items], nextOffset: 80),
        act: (cubit) => cubit.refresh(),
        skip: 1,
        expect: () => [
          _loaded(
            [..._page0.items, ..._page1.items],
            nextOffset: 80,
          ).copyWith(refreshFailure: () => const OfflineFailure()),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a refresh without a list shows the saved first page with its notice',
        setUp: () =>
            when(() => repository.watchPage(offset: 0, forceRefresh: true))
                .thenAnswer(
                  (_) => Stream.value(
                    Fetched(
                      _page0,
                      staleBecause: const PokemonNoResponseException(),
                    ),
                  ),
                ),
        build: build,
        seed: () => const PokedexState(
          status: PokedexStatus.failure,
          failure: NoResponseFailure(),
        ),
        act: (cubit) => cubit.refresh(),
        skip: 1,
        expect: () => [
          _loaded(_page0.items)
              .copyWith(savedData: () => SavedDataNotice.couldNotUpdate),
        ],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a successful refresh clears the notice',
        setUp: () => answerPage(0, () async => _page0, forceRefresh: true),
        build: build,
        seed: () =>
            _loaded(_page0.items)
                .copyWith(savedData: () => SavedDataNotice.offline),
        act: (cubit) => cubit.refresh(),
        skip: 1,
        expect: () => [_loaded(_page0.items)],
      );

      blocTest<PokedexCubit, PokedexState>(
        'a refresh with no response while offline reports offline',
        setUp: () {
          systemOffline();
          answerPage(
            0,
            () => Future.error(const PokemonNoResponseException()),
            forceRefresh: true,
          );
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) => cubit.refresh(),
        skip: 1,
        expect: () => [
          _loaded(_page0.items)
              .copyWith(refreshFailure: () => const OfflineFailure()),
        ],
      );

      late Completer<bool> nextPageOfflineAnswer;
      blocTest<PokedexCubit, PokedexState>(
        'a refresh while a next-page failure is classified drops that failure',
        setUp: () {
          nextPageOfflineAnswer = Completer<bool>();
          when(() => networkStatus.isOffline())
              .thenAnswer((_) => nextPageOfflineAnswer.future);
          answerPage(
            40,
            () => Future.error(const PokemonNoResponseException()),
          );
          answerPage(0, () async => _page0, forceRefresh: true);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          final loadMore = cubit.loadMore();
          await Future<void>.delayed(Duration.zero);
          await cubit.refresh();
          nextPageOfflineAnswer.complete(false);
          await loadMore;
        },
        verify: (cubit) => expect(cubit.state, _loaded(_page0.items)),
      );

      late Completer<bool> offlineAnswer;
      blocTest<PokedexCubit, PokedexState>(
        'a refresh while the network state is asked drops the old failure',
        setUp: () {
          offlineAnswer = Completer<bool>();
          when(() => networkStatus.isOffline())
              .thenAnswer((_) => offlineAnswer.future);
          answerPage(0, () => Future.error(const PokemonNoResponseException()));
          answerPage(0, () async => _page0, forceRefresh: true);
        },
        build: build,
        act: (cubit) async {
          final load = cubit.load();
          await Future<void>.delayed(Duration.zero);
          await cubit.refresh();
          // The first load resumes after the refresh replaced its result.
          offlineAnswer.complete(true);
          await load;
        },
        expect: () => [
          const PokedexState(status: PokedexStatus.loading),
          const PokedexState(status: PokedexStatus.loading, isRefreshing: true),
          _loaded(_page0.items),
        ],
      );
    });
  });
}
