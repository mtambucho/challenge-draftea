import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokedex/pokemon_detail/pokemon_detail.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

import '../../helpers/pokemon_detail_fixture.dart';

class _MockRepository extends Mock implements PokemonRepository;

class _MockNetworkStatus extends Mock implements NetworkStatus;

void main() {
  group(PokemonDetailCubit, () {
    late PokemonRepository repository;
    late NetworkStatus networkStatus;
    final detail = pokemonDetailFixture();
    final updated = PokemonDetail(
      id: detail.id,
      name: 'updated-${detail.name}',
      heightMetres: detail.heightMetres,
      weightKilograms: detail.weightKilograms,
      types: detail.types,
      stats: detail.stats,
      abilities: detail.abilities,
      artworkUrl: detail.artworkUrl,
    );
    setUp(() {
      repository = _MockRepository();
      networkStatus = _MockNetworkStatus();
      when(() => networkStatus.isOffline()).thenAnswer((_) async => false);
    });
    PokemonDetailCubit build() => PokemonDetailCubit(
      repository: repository,
      classifier: FailureClassifier(networkStatus: networkStatus),
      id: 25,
    );
    void answer(Stream<Fetched<PokemonDetail>> Function() results) =>
        when(() => repository.watchPokemon(25)).thenAnswer((_) => results());
    void answerError(Object error) => answer(() => Stream.error(error));

    /// The expired saved [detail], followed by what [update] delivers.
    Stream<Fetched<PokemonDetail>> revalidating(
      FutureOr<Fetched<PokemonDetail>> Function() update,
    ) async* {
      yield Fetched(detail, isRevalidating: true);
      yield await update();
    }

    group('load', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'loads the requested detail',
        setUp: () => answer(() => Stream.value(Fetched(detail))),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.watchPokemon(25)).called(1),
      );
      for (final (failure, expected)
          in <(PokemonRepositoryException, PokemonDetailState)>[
            (
              const PokemonNoResponseException(),
              const PokemonDetailError(NoResponseFailure()),
            ),
            (
              const PokemonBadResponseException(),
              const PokemonDetailError(ServerFailure()),
            ),
            (const PokemonNotFoundException(), const PokemonDetailNotFound()),
          ]) {
        blocTest<PokemonDetailCubit, PokemonDetailState>(
          'maps ${failure.runtimeType}',
          setUp: () => answerError(failure),
          build: build,
          act: (c) => c.load(),
          expect: () => [const PokemonDetailLoading(), expected],
        );
      }
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'shows an error and reports it when the failure is not a '
        'repository error',
        setUp: () => answerError(StateError('bug')),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailError(ServerFailure()),
        ],
        errors: () => [isA<StateError>()],
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'shows an error and reports it when the repository delivers '
        'nothing',
        setUp: () => answer(Stream.empty),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailError(ServerFailure()),
        ],
        errors: () => [isA<StateError>()],
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'reports offline when no response came and the system reports no '
        'network',
        setUp: () {
          answerError(const PokemonNoResponseException());
          when(() => networkStatus.isOffline()).thenAnswer((_) async => true);
        },
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailError(OfflineFailure()),
        ],
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'does not ask the network state after a server error',
        setUp: () => answerError(const PokemonBadResponseException()),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailError(ServerFailure()),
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
        blocTest<PokemonDetailCubit, PokemonDetailState>(
          'shows saved data as ${expected.name} after '
          '${reason.runtimeType} (system offline: $offline)',
          setUp: () {
            answer(() => Stream.value(Fetched(detail, staleBecause: reason)));
            when(() => networkStatus.isOffline())
                .thenAnswer((_) async => offline);
          },
          build: build,
          act: (c) => c.load(),
          expect: () => [
            const PokemonDetailLoading(),
            PokemonDetailLoaded(detail, savedData: expected),
          ],
        );
      }
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'ignores repeated loads while pending',
        setUp: () => answer(() => Stream.value(Fetched(detail))),
        build: build,
        act: (c) => Future.wait([c.load(), c.load(), c.load()]),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.watchPokemon(25)).called(1),
      );
      test('does not emit after closing during a request', () async {
        final completer = Completer<Fetched<PokemonDetail>>();
        answer(() => Stream.fromFuture(completer.future));
        final cubit = build();
        final states = <PokemonDetailState>[];
        final subscription = cubit.stream.listen(states.add);
        final load = cubit.load();
        await cubit.close();
        completer.complete(Fetched(detail));
        await load;
        await subscription.cancel();
        expect(states, [const PokemonDetailLoading()]);
      });
      test('does not emit after closing while it asks the network '
          'state', () async {
        final offline = Completer<bool>();
        answerError(const PokemonNoResponseException());
        when(() => networkStatus.isOffline()).thenAnswer((_) => offline.future);
        final cubit = build();
        final states = <PokemonDetailState>[];
        final subscription = cubit.stream.listen(states.add);
        final load = cubit.load();
        await Future<void>.delayed(Duration.zero);
        await cubit.close();
        offline.complete(true);
        await load;
        await subscription.cancel();
        expect(states, [const PokemonDetailLoading()]);
      });
    });
    group('load with an expired saved detail', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'shows the saved detail without a notice, then the fresh one',
        setUp: () => answer(() => revalidating(() => Fetched(updated))),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
          PokemonDetailLoaded(updated),
        ],
      );
      late Completer<Fetched<PokemonDetail>> update;
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'shows the saved detail before the update arrives',
        setUp: () {
          update = Completer();
          answer(() => revalidating(() => update.future));
        },
        build: build,
        act: (c) async {
          unawaited(c.load());
          await Future<void>.delayed(Duration.zero);
        },
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        tearDown: () => update.complete(Fetched(updated)),
      );
      for (final (reason, offline, expected)
          in <(PokemonRepositoryException, bool, SavedDataNotice)>[
            (const PokemonNoResponseException(), true, SavedDataNotice.offline),
            (
              const PokemonBadResponseException(),
              false,
              SavedDataNotice.couldNotUpdate,
            ),
          ]) {
        blocTest<PokemonDetailCubit, PokemonDetailState>(
          'keeps the saved detail and adds the ${expected.name} notice when '
          'the update fails with ${reason.runtimeType}',
          setUp: () {
            when(() => networkStatus.isOffline())
                .thenAnswer((_) async => offline);
            answer(
              () => revalidating(() => Fetched(detail, staleBecause: reason)),
            );
          },
          build: build,
          act: (c) => c.load(),
          expect: () => [
            const PokemonDetailLoading(),
            PokemonDetailLoaded(detail),
            PokemonDetailLoaded(detail, savedData: expected),
          ],
        );
      }
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'shows not found when the update gets a 404',
        setUp: () => answer(
          () => revalidating(() => throw const PokemonNotFoundException()),
        ),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
          const PokemonDetailNotFound(),
        ],
      );
      late StreamController<Fetched<PokemonDetail>> results;
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'ignores load and retry while the update is in flight',
        setUp: () {
          results = StreamController()
            ..add(Fetched(detail, isRevalidating: true));
          answer(() => results.stream);
        },
        build: build,
        act: (c) async {
          unawaited(c.load());
          await Future<void>.delayed(Duration.zero);
          await c.load();
          await c.retry();
        },
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.watchPokemon(25)).called(1),
        tearDown: () => results.close(),
      );
      test('stops listening when closed during the update, without '
          'emitting or reporting an error', () async {
        final results = StreamController<Fetched<PokemonDetail>>()
          ..add(Fetched(detail, isRevalidating: true));
        answer(() => results.stream);
        final cubit = build();
        final states = <PokemonDetailState>[];
        final subscription = cubit.stream.listen(states.add);
        final load = cubit.load();
        await Future<void>.delayed(Duration.zero);

        await cubit.close();
        await load;

        expect(results.hasListener, isFalse);
        // A late result has nowhere to go.
        results
          ..add(Fetched(updated))
          ..addError(const PokemonNotFoundException());
        await Future<void>.delayed(Duration.zero);
        await subscription.cancel();
        expect(states, [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ]);
        unawaited(results.close());
      });
    });
    group('retry', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'retries an error once despite repeated taps',
        setUp: () => answer(() => Stream.value(Fetched(detail))),
        build: build,
        seed: () => const PokemonDetailError(NoResponseFailure()),
        act: (c) => Future.wait([c.retry(), c.retry(), c.retry()]),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.watchPokemon(25)).called(1),
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'retries the same id after a real failure',
        build: build,
        act: (c) async {
          answerError(const PokemonNoResponseException());
          await c.load();
          answer(() => Stream.value(Fetched(detail)));
          await c.retry();
        },
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailError(NoResponseFailure()),
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.watchPokemon(25)).called(2),
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'does not retry not found',
        build: build,
        seed: () => const PokemonDetailNotFound(),
        act: (c) => c.retry(),
        expect: () => <PokemonDetailState>[],
        verify: (_) => verifyNever(() => repository.watchPokemon(any<int>())),
      );
    });
  });
}
