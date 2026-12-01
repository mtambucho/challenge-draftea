/// The closed set of errors the repository throws (decision D7).
///
/// The rest of the app never sees `dio` or storage errors: it switches over
/// these three cases.
sealed class PokemonRepositoryException implements Exception {
  const new([this.cause]);

  /// The lower-level failure, for logs. Not meant for the user.
  final Object? cause;
}

/// No response arrived: connection error or timeout.
///
/// It does not mean the device is offline: the app says so only when the
/// system also reports no network (decision D19).
final class PokemonNoResponseException extends PokemonRepositoryException {
  /// Creates the error, keeping the lower-level [cause].
  const new([super.cause]);

  @override
  String toString() => 'PokemonNoResponseException: $cause';
}

/// The server answered with an error, or with a body of the wrong shape.
final class PokemonBadResponseException extends PokemonRepositoryException {
  /// Creates the error, keeping the lower-level [cause].
  const new([super.cause]);

  @override
  String toString() => 'PokemonBadResponseException: $cause';
}

/// The server answered 404: the requested resource does not exist.
final class PokemonNotFoundException extends PokemonRepositoryException {
  /// Creates the error, keeping the lower-level [cause].
  const new([super.cause]);

  @override
  String toString() => 'PokemonNotFoundException: $cause';
}
