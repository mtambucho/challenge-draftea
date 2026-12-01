import 'package:equatable/equatable.dart';

/// Why loading data failed, as the user is told (spec, F3).
///
/// Every screen that shows a failure (full-screen state, load-more footer,
/// refresh notice, saved-data banner) switches over these three cases. A
/// "not found" answer is not a failure of this kind: the detail handles it
/// as its own state.
///
/// Values come from `FailureClassifier`, never from an exception alone.
sealed class LoadFailure extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// The request got no response and the system reports no network interface
/// at all (airplane mode, Wi-Fi and mobile data off).
final class OfflineFailure extends LoadFailure {
  const new();
}

/// The request got no response although the device has a network: timeout,
/// DNS failure, refused connection or a failed handshake. The server may be
/// down or unreachable from this network.
final class NoResponseFailure extends LoadFailure {
  const new();
}

/// The server answered, but with an error status or with a body of the
/// wrong shape.
final class ServerFailure extends LoadFailure {
  const new();
}
