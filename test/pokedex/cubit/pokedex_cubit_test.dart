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
      when(networkStatus.hasNetworkInterface).thenAnswer((_) async => true);
    });

    void answerPage(
      int offset,
      Future<PokemonPage> Function() answer, {
      bool forceRefresh = false,
    }) {
      when(
        () => repository.fetchPage(offset: offset, forceRefresh: forceRefresh),
      ).thenAnswer((_) => answer());
    }

    void answerAnyPage(Future<PokemonPage> Function() answer) {
      when(
        () => repository.fetchPage(
          offset: any(named: 'offset'),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) => answer());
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
        verify: (_) => verify(() => repository.fetchPage(offset: 0)).called(1),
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
        'emits an offline failure when nothing answered and the system '
        'reports no network',
        setUp: () {
          answerPage(0, () => Future.error(const PokemonNoResponseException()));
          when(networkStatus.hasNetworkInterface)
              .thenAnswer((_) async => false);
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
        'does not ask for the network when the server answered with an error',
        setUp: () => answerPage(
          0,
          () => Future.error(const PokemonBadResponseException()),
        ),
        build: build,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => [
          const PokedexState(
            status: PokedexStatus.failure,
            failure: ServerFailure(),
          ),
        ],
        verify: (_) => verifyNever(networkStatus.hasNetworkInterface),
      );

      late Completer<bool> firstPageNetwork;
      blocTest<PokedexCubit, PokedexState>(
        'drops a first-page failure still being classified when a refresh '
        'replaces the load',
        setUp: () {
          firstPageNetwork = Completer();
          answerPage(0, () => Future.error(const PokemonNoResponseException()));
          answerPage(0, () async => _page0, forceRefresh: true);
          when(networkStatus.hasNetworkInterface)
              .thenAnswer((_) => firstPageNetwork.future);
        },
        build: build,
        act: (cubit) async {
          final load = cubit.load();
          await Future<void>.delayed(Duration.zero);
          await cubit.refresh();
          firstPageNetwork.complete(true);
          await load;
        },
        verify: (cubit) => expect(cubit.state, _loaded(_page0.items)),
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
          () => repository.fetchPage(offset: any(named: 'offset')),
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
          verify(() => repository.fetchPage(offset: 80)).called(1);
          verifyNever(() => repository.fetchPage(offset: 120));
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
        verify: (_) => verify(() => repository.fetchPage(offset: 40)).called(1),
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
        'reports an offline next-page failure when the system has no network',
        setUp: () {
          answerPage(
            40,
            () => Future.error(const PokemonNoResponseException()),
          );
          when(networkStatus.hasNetworkInterface)
              .thenAnswer((_) async => false);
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

      late Completer<bool> networkAnswer;
      blocTest<PokedexCubit, PokedexState>(
        'drops a next-page failure still being classified when a refresh '
        'replaces the list',
        setUp: () {
          networkAnswer = Completer();
          answerPage(
            40,
            () => Future.error(const PokemonNoResponseException()),
          );
          answerPage(0, () async => _page0, forceRefresh: true);
          when(networkStatus.hasNetworkInterface)
              .thenAnswer((_) => networkAnswer.future);
        },
        build: build,
        seed: () => _loaded(_page0.items),
        act: (cubit) async {
          final loadMore = cubit.loadMore();
          await Future<void>.delayed(Duration.zero);
          await cubit.refresh();
          networkAnswer.complete(true);
          await loadMore;
        },
        verify: (cubit) => expect(cubit.state, _loaded(_page0.items)),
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
          () => repository.fetchPage(offset: any(named: 'offset')),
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
          verify(() => repository.fetchPage(offset: 40)).called(2);
          verifyNever(() => repository.fetchPage(offset: 80));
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
            verify(() => repository.fetchPage(offset: 0, forceRefresh: true))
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
        'reports an offline refresh failure when the system has no network',
        setUp: () {
          answerPage(
            0,
            () => Future.error(const PokemonNoResponseException()),
            forceRefresh: true,
          );
          when(networkStatus.hasNetworkInterface)
              .thenAnswer((_) async => false);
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
        verify: (_) => verifyNever(() => repository.fetchPage(offset: 40)),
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
              verify(() => repository.fetchPage(offset: 0, forceRefresh: true))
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
            verify(() => repository.fetchPage(offset: 0, forceRefresh: true))
                .called(1),
      );
    });
  });
}
