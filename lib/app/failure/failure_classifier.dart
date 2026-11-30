import 'package:pokedex/app/failure/load_failure.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The single place that turns a repository error into a [LoadFailure]
/// (spec, F3; decision D19).
///
/// "Offline" is never derived from the exception alone: only a failure
/// without a response asks [NetworkStatus], and only the absence of any
/// network interface makes it an [OfflineFailure].
class FailureClassifier {
  new({required this._networkStatus});

  final NetworkStatus _networkStatus;

  /// The failure the user is told about for [error].
  ///
  /// A 404 maps to [ServerFailure]: the screens that have a "not found"
  /// state check for [PokemonNotFoundException] before classifying.
  Future<LoadFailure> classify(PokemonRepositoryException error) async {
    return switch (error) {
      PokemonNoResponseException() =>
        await _networkStatus.hasNetworkInterface()
            ? const NoResponseFailure()
            : const OfflineFailure(),
      PokemonBadResponseException() ||
      PokemonNotFoundException() => const ServerFailure(),
    };
  }
}
