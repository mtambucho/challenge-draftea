import 'package:connectivity_plus/connectivity_plus.dart';

/// Asks the system whether the device has any network interface (spec, F3;
/// decision D19).
///
/// It wraps `connectivity_plus`, a Flutter plugin, so it lives in `lib/app/`
/// and not in the packages. On Web the plugin reads `navigator.onLine`.
///
/// It is only consulted after a request failed without a response, to tell
/// "offline" from "can't reach the server". It never decides whether a
/// request is attempted.
class NetworkStatus {
  new({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  /// Whether the system reports at least one network interface.
  ///
  /// A network does not guarantee Internet access, so `true` never means the
  /// server is reachable. If the system cannot answer, it returns `true`:
  /// the app must not claim to be offline without the system saying so.
  Future<bool> hasNetworkInterface() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return results.any((result) => result != ConnectivityResult.none);
    } on Object {
      return true;
    }
  }
}
