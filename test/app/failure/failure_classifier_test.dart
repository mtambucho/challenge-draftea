import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app/failure/failure.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

class _MockNetworkStatus extends Mock implements NetworkStatus;

void main() {
  group(FailureClassifier, () {
    late NetworkStatus networkStatus;
    late FailureClassifier classifier;

    setUp(() {
      networkStatus = _MockNetworkStatus();
      classifier = FailureClassifier(networkStatus: networkStatus);
    });

    void hasNetwork(bool value) {
      when(networkStatus.hasNetworkInterface).thenAnswer((_) async => value);
    }

    group('classify', () {
      test('returns offline for no response when the system has no '
          'network', () async {
        hasNetwork(false);
        expect(
          await classifier.classify(const PokemonNoResponseException()),
          const OfflineFailure(),
        );
      });

      test('returns no response for no response when the system has a '
          'network', () async {
        hasNetwork(true);
        expect(
          await classifier.classify(const PokemonNoResponseException()),
          const NoResponseFailure(),
        );
      });

      test('returns server for an error status or an invalid body', () async {
        expect(
          await classifier.classify(
            PokemonBadResponseException(PokemonApiHttpException(500)),
          ),
          const ServerFailure(),
        );
        expect(
          await classifier.classify(
            const PokemonBadResponseException(
              PokemonApiFormatException('missing results'),
            ),
          ),
          const ServerFailure(),
        );
        verifyNever(networkStatus.hasNetworkInterface);
      });

      test('returns server for a 404, which screens without a not found '
          'state show as an error', () async {
        expect(
          await classifier.classify(const PokemonNotFoundException()),
          const ServerFailure(),
        );
      });

      test('returns server for an error status even without a network: an '
          'answer arrived', () async {
        hasNetwork(false);
        expect(
          await classifier.classify(const PokemonBadResponseException()),
          const ServerFailure(),
        );
        verifyNever(networkStatus.hasNetworkInterface);
      });

      const timeout = PokemonNoResponseException(
        PokemonApiConnectionException('connectionTimeout: took too long'),
      );

      test('returns no response for a timeout with a network', () async {
        hasNetwork(true);
        expect(await classifier.classify(timeout), const NoResponseFailure());
      });

      test('returns offline for a timeout without a network', () async {
        hasNetwork(false);
        expect(await classifier.classify(timeout), const OfflineFailure());
      });

      test('never derives offline from the error alone', () async {
        // A DNS failure reads like "offline", but the system has a network.
        hasNetwork(true);
        expect(
          await classifier.classify(
            const PokemonNoResponseException(
              PokemonApiConnectionException(
                'connectionError: Failed host lookup: pokeapi.co',
              ),
            ),
          ),
          const NoResponseFailure(),
        );
        verify(networkStatus.hasNetworkInterface).called(1);
      });
    });
  });
}
