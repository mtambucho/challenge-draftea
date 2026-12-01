import 'package:equatable/equatable.dart';
import 'package:pokemon_repository/src/pokemon_repository_exception.dart';

/// What the repository returns: a [value], whether it came from the cache
/// and, when it is a saved copy shown because updating it failed, the
/// failure (spec, F3).
final class Fetched<T> extends Equatable {
  /// Creates a result. Without [staleBecause] the value is current: fresh
  /// from the network or, with [isFromCache], saved and within its TTL. A
  /// stale value always comes from the cache.
  const new(this.value, {bool isFromCache = false, this.staleBecause})
    : isFromCache = isFromCache || staleBecause != null;

  /// The data to show.
  final T value;

  /// Whether [value] was read from the cache and not received from the
  /// network. A current saved value says nothing about the network.
  final bool isFromCache;

  /// Why a saved copy is shown instead of fresh data. It is a
  /// [PokemonNoResponseException] or a [PokemonBadResponseException], never
  /// a [PokemonNotFoundException]: a 404 takes precedence over saved data.
  final PokemonRepositoryException? staleBecause;

  /// Whether [value] is a saved copy that could not be updated.
  bool get isStale => staleBecause != null;

  @override
  List<Object?> get props => [value, isFromCache, staleBecause];
}
