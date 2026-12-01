import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether the system reports that the device has no network at all (spec,
/// F3; decision D19).
///
/// It is asked after a request failed with no response, to choose the
/// message; it never decides whether to try a data request. It does decide
/// one image: with no network the detail shows the saved illustration
/// instead of trying the animated model (D41). "Has a network" does not
/// mean "reaches the Internet", so only its absence is reported.
class NetworkStatus {
  /// Creates the service. A [connectivity] can be passed in tests.
  new({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  /// True only when the system reports no network of any kind (airplane
  /// mode, Wi-Fi and mobile data off). On Web it reflects
  /// `navigator.onLine`. If the system cannot be asked, or takes longer than
  /// [_timeout], it is false: the app never claims to be offline without the
  /// system saying so.
  Future<bool> isOffline() async {
    try {
      return _isNone(await _connectivity.checkConnectivity().timeout(_timeout));
    } on Object {
      return false;
    }
  }

  /// [isOffline] each time the system reports a change of network. A
  /// failure of the stream reads as "not offline", as in [isOffline].
  Stream<bool> watchOffline() => _connectivity.onConnectivityChanged
      .map(_isNone)
      .handleError((Object _) {})
      .distinct();

  static bool _isNone(List<ConnectivityResult> results) =>
      results.isNotEmpty &&
      results.every((result) => result == ConnectivityResult.none);

  /// The check runs after a failed request, before the user sees the error,
  /// so it must not keep the screen on its loading state.
  static const _timeout = Duration(seconds: 2);
}
