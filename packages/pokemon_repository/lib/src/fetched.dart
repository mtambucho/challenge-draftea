import 'package:equatable/equatable.dart';
import 'package:pokemon_repository/src/pokemon_repository_exception.dart';

/// One result of the repository: a [value], whether it came from the cache
/// and, when it is a saved copy shown because updating it failed, the
/// failure (spec, F3).
final class Fetched<T> extends Equatable {
  /// Creates a result. Without [staleBecause] or [isRevalidating] the value
  /// is current: fresh from the network or, with [isFromCache], saved and
  /// within its TTL. A stale or revalidating value always comes from the
  /// cache, and a value cannot be both.
  const new(
    this.value, {
    bool isFromCache = false,
    this.staleBecause,
    this.isRevalidating = false,
  }) : assert(
         !isRevalidating || staleBecause == null,
         'A value being updated has not failed to update yet.',
       ),
       isFromCache = isFromCache || staleBecause != null || isRevalidating;

  /// The data to show.
  final T value;

  /// Whether [value] was read from the cache and not received from the
  /// network. A current saved value says nothing about the network.
  final bool isFromCache;

  /// Why a saved copy is shown instead of fresh data. It is a
  /// [PokemonNoResponseException] or a [PokemonBadResponseException], never
  /// a [PokemonNotFoundException]: a 404 takes precedence over saved data.
  final PokemonRepositoryException? staleBecause;

  /// Whether [value] is a saved copy past its TTL that the repository is
  /// updating right now (stale-while-revalidate).
  ///
  /// It is never the last result of its stream: another one follows, with
  /// the fresh value, the same value marked with [staleBecause] if the
  /// update failed, or an error (a 404 on a detail).
  final bool isRevalidating;

  /// Whether [value] is a saved copy that could not be updated.
  bool get isStale => staleBecause != null;

  @override
  List<Object?> get props => [value, isFromCache, staleBecause, isRevalidating];
}
