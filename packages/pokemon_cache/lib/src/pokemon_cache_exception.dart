/// The local storage failed to read, write or delete an entry.
///
/// The repository catches it: a storage failure never hides a valid remote
/// response (spec, F3).
final class PokemonCacheException implements Exception {
  /// Creates an exception that wraps the storage [cause].
  const new(this.cause);

  /// The original error.
  final Object cause;

  @override
  String toString() => 'PokemonCacheException: $cause';
}
