import 'package:equatable/equatable.dart';
import 'package:pokemon_repository/src/pokemon_repository_exception.dart';

/// What the repository returns: a [value] and, when it is a saved copy
/// shown because updating it failed, the failure (spec, F3).
final class Fetched<T> extends Equatable {
  /// Creates a result. Without [staleBecause] the value is current: fresh
  /// from the network or saved and within its TTL.
  const new(this.value, {this.staleBecause});

  /// The data to show.
  final T value;

  /// Why a saved copy is shown instead of fresh data. It is a
  /// [PokemonNoResponseException] or a [PokemonBadResponseException], never
  /// a [PokemonNotFoundException]: a 404 takes precedence over saved data.
  final PokemonRepositoryException? staleBecause;

  /// Whether [value] is a saved copy that could not be updated.
  bool get isStale => staleBecause != null;

  @override
  List<Object?> get props => [value, staleBecause];
}
