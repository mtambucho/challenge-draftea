import 'package:pokedex/data/cache/cache.dart';

/// Orders cache changes made by overlapping network requests in this process.
final class CacheWriteCoordinator {
  int _requests = 0;
  final _lastChangedBy = <Object, int>{};

  /// Records the start of a network request and returns its sequence number.
  int startRequest() => ++_requests;

  /// Applies a change unless a later-started request already changed [entry].
  /// Cache failures do not prevent valid network data from being displayed.
  Future<void> change(
    Object entry,
    int request,
    Future<void> Function() write,
  ) async {
    if ((_lastChangedBy[entry] ?? 0) > request) return;
    _lastChangedBy[entry] = request;
    try {
      await write();
    } on PokemonCacheException {
      // The network result remains usable even if persistence fails.
    }
  }
}
