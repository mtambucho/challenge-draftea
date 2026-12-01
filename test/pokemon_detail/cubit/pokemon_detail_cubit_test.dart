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
    group('load', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'loads the requested detail',
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenAnswer((_) async => Fetched(detail)),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.fetchPokemon(25)).called(1),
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
          setUp: () =>
              when(() => repository.fetchPokemon(25)).thenThrow(failure),
          build: build,
          act: (c) => c.load(),
          expect: () => [const PokemonDetailLoading(), expected],
        );
      }
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'shows an error and reports it when the failure is not a '
        'repository error',
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenThrow(StateError('bug')),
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
          when(() => repository.fetchPokemon(25))
              .thenThrow(const PokemonNoResponseException());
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
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenThrow(const PokemonBadResponseException()),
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
            when(() => repository.fetchPokemon(25))
                .thenAnswer((_) async => Fetched(detail, staleBecause: reason));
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
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenAnswer((_) async => Fetched(detail)),
        build: build,
        act: (c) => Future.wait([c.load(), c.load(), c.load()]),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.fetchPokemon(25)).called(1),
      );
      test('does not emit after closing during a request', () async {
        final completer = Completer<Fetched<PokemonDetail>>();
        when(() => repository.fetchPokemon(25))
            .thenAnswer((_) => completer.future);
        final cubit = build();
        final load = cubit.load();
        await cubit.close();
        completer.complete(Fetched(detail));
        await load;
      });
      test('does not emit after closing while it asks the network '
          'state', () async {
        final offline = Completer<bool>();
        when(() => repository.fetchPokemon(25))
            .thenThrow(const PokemonNoResponseException());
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
    group('retry', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'retries an error once despite repeated taps',
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenAnswer((_) async => Fetched(detail)),
        build: build,
        seed: () => const PokemonDetailError(NoResponseFailure()),
        act: (c) => Future.wait([c.retry(), c.retry(), c.retry()]),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.fetchPokemon(25)).called(1),
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'retries the same id after a real failure',
        build: build,
        act: (c) async {
          when(() => repository.fetchPokemon(25))
              .thenThrow(const PokemonNoResponseException());
          await c.load();
          when(() => repository.fetchPokemon(25))
              .thenAnswer((_) async => Fetched(detail));
          await c.retry();
        },
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailError(NoResponseFailure()),
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.fetchPokemon(25)).called(2),
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'does not retry not found',
        build: build,
        seed: () => const PokemonDetailNotFound(),
        act: (c) => c.retry(),
        expect: () => <PokemonDetailState>[],
        verify: (_) => verifyNever(() => repository.fetchPokemon(any())),
      );
    });
  });
}
