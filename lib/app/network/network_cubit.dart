import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pokedex/app/network_status.dart';

/// Whether the system reports any network (spec, F2; D41).
enum DeviceNetwork {
  /// Not asked yet: the first answer of the system takes at most 2 s.
  unknown,

  /// Some network: Wi-Fi, mobile data or other. It may still not reach the
  /// Internet.
  available,

  /// None at all: airplane mode, or Wi-Fi and mobile data off.
  none,
}

/// The network the system reports, for the whole app: the detail uses it
/// to choose between the animated model and the saved illustration, and to
/// try the animation again when a network comes back.
///
/// It starts as [DeviceNetwork.unknown] until the system answers. If the
/// system cannot be asked, it reports [DeviceNetwork.available]: the app
/// never claims to be offline without the system saying so.
class NetworkCubit extends Cubit<DeviceNetwork> {
  new({required this._networkStatus}) : super(DeviceNetwork.unknown);

  final NetworkStatus _networkStatus;
  StreamSubscription<bool>? _changes;

  /// Asks the system once and then follows its changes. Calls after the
  /// first are ignored.
  Future<void> watch() async {
    if (_changes != null || isClosed) return;
    var changed = false;
    _changes = _networkStatus.watchOffline().listen((offline) {
      changed = true;
      _report(offline);
    });
    final offline = await _networkStatus.isOffline();
    // A change reported meanwhile is newer than this answer.
    if (!changed) _report(offline);
  }

  void _report(bool offline) {
    final network = offline ? DeviceNetwork.none : DeviceNetwork.available;
    if (!isClosed && network != state) emit(network);
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    return await super.close();
  }
}
