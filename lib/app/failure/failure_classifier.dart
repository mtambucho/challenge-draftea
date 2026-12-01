import 'package:pokedex/app/failure/load_failure.dart';
import 'package:pokedex/app/failure/saved_data_notice.dart';
import 'package:pokedex/app/network_status.dart';
import 'package:pokemon_repository/pokemon_repository.dart';

/// The single place that turns a repository error into what the user is
/// told (spec, F3; decisions D19 and D27).
///
/// "Offline" is never derived from the exception alone: only a failure
/// without a response asks [NetworkStatus], and only a system that reports
/// no network at all makes it offline.
class FailureClassifier {
  new({required this._networkStatus});

  final NetworkStatus _networkStatus;

  /// The failure shown for [error] when there is nothing saved to show.
  ///
  /// A 404 maps to [ServerFailure]: the screens that have a "not found"
  /// state check for [PokemonNotFoundException] before classifying.
  Future<LoadFailure> classify(PokemonRepositoryException error) async {
    return switch (error) {
      PokemonNoResponseException() =>
        await _networkStatus.isOffline()
            ? const OfflineFailure()
            : const NoResponseFailure(),
      PokemonBadResponseException() ||
      PokemonNotFoundException() => const ServerFailure(),
    };
  }

  /// The banner shown over saved data that could not be updated because of
  /// [error], with the same rule as [classify].
  Future<SavedDataNotice> savedDataNotice(
    PokemonRepositoryException error,
  ) async {
    return switch (await classify(error)) {
      OfflineFailure() => SavedDataNotice.offline,
      NoResponseFailure() || ServerFailure() => SavedDataNotice.couldNotUpdate,
    };
  }
}
