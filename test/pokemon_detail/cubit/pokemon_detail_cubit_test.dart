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
      when(networkStatus.hasNetworkInterface).thenAnswer((_) async => true);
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
                .thenAnswer((_) async => detail),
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
        'reports offline when nothing answered and the system has no network',
        setUp: () {
          when(() => repository.fetchPokemon(25))
              .thenThrow(const PokemonNoResponseException());
          when(networkStatus.hasNetworkInterface)
              .thenAnswer((_) async => false);
        },
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailError(OfflineFailure()),
        ],
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'reports not found without asking for the network',
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenThrow(const PokemonNotFoundException()),
        build: build,
        act: (c) => c.load(),
        expect: () => [
          const PokemonDetailLoading(),
          const PokemonDetailNotFound(),
        ],
        verify: (_) => verifyNever(networkStatus.hasNetworkInterface),
      );
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'ignores repeated loads while pending',
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenAnswer((_) async => detail),
        build: build,
        act: (c) => Future.wait([c.load(), c.load(), c.load()]),
        expect: () => [
          const PokemonDetailLoading(),
          PokemonDetailLoaded(detail),
        ],
        verify: (_) => verify(() => repository.fetchPokemon(25)).called(1),
      );
      test(
        'does not emit after closing while the failure is classified',
        () async {
          final network = Completer<bool>();
          when(() => repository.fetchPokemon(25))
              .thenThrow(const PokemonNoResponseException());
          when(networkStatus.hasNetworkInterface)
              .thenAnswer((_) => network.future);
          final cubit = build();
          final states = <PokemonDetailState>[];
          final subscription = cubit.stream.listen(states.add);
          final load = cubit.load();
          await Future<void>.delayed(Duration.zero);
          await cubit.close();
          network.complete(false);
          await load;
          await subscription.cancel();
          expect(states, [const PokemonDetailLoading()]);
        },
      );
      test('does not emit after closing during a request', () async {
        final completer = Completer<PokemonDetail>();
        when(() => repository.fetchPokemon(25))
            .thenAnswer((_) => completer.future);
        final cubit = build();
        final load = cubit.load();
        await cubit.close();
        completer.complete(detail);
        await load;
      });
    });
    group('retry', () {
      blocTest<PokemonDetailCubit, PokemonDetailState>(
        'retries an error once despite repeated taps',
        setUp: () =>
            when(() => repository.fetchPokemon(25))
                .thenAnswer((_) async => detail),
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
              .thenAnswer((_) async => detail);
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
