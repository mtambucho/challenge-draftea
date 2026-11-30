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
  /// server is reachable. Only an explicit "none" from the system gives
  /// `false`: if the system fails, takes longer than [_timeout] or reports
  /// nothing, it returns `true`, because the app must not claim to be offline
  /// without the system saying so.
  Future<bool> hasNetworkInterface() async {
    try {
      final results = await _connectivity.checkConnectivity().timeout(_timeout);
      if (results.isEmpty) return true;
      return results.any((result) => result != ConnectivityResult.none);
    } on Object {
      return true;
    }
  }

  /// The check runs after a failed request, before the user sees the error,
  /// so it must not hang the screen on its loading state.
  static const _timeout = Duration(seconds: 2);
}
