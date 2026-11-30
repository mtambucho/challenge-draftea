/// A failure of `PokemonApiClient`. It is the only kind of error the client
/// throws.
///
/// Callers switch over the three cases to decide what the failure means:
/// no response at all, a response with an error status, or a response whose
/// body does not have the expected shape.
sealed class PokemonApiException implements Exception {
  const new(this.message);

  /// Description of the failure, for logs. Not meant for the user.
  final String message;

  @override
  String toString() => 'PokemonApiException: $message';
}

/// No response arrived: connection error, timeout or cancelled request.
///
/// It does not mean that the device is offline: the server may be down or
/// unreachable from this network.
final class PokemonApiConnectionException extends PokemonApiException {
  /// Creates a connection failure described by [message].
  const new(super.message);
}

/// The server answered with a status other than 200.
final class PokemonApiHttpException extends PokemonApiException {
  /// Creates a failure for the HTTP [statusCode] the server answered with.
  new(this.statusCode) : super('HTTP $statusCode');

  /// The HTTP status of the response.
  final int statusCode;
}

/// The server answered 200, but the body is not the expected JSON.
final class PokemonApiFormatException extends PokemonApiException {
  /// Creates a format failure described by [message].
  const new(super.message);
}
