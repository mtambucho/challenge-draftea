import 'dart:async';

import 'package:pokemon_repository/pokemon_repository.dart';

/// The page requests of the list that are in flight, and the rule that
/// invalidates them (spec, F1 and F3).
///
/// Every request remembers the [generation] it started in. A refresh, or
/// closing the list, calls [invalidate]: the streams being listened to are
/// cancelled and whatever still arrives for an older generation is dropped
/// ([isCurrent]).
class PageRequests {
  int _generation = 0;
  final _listening = <StreamIterator<Fetched<PokemonPage>>>{};
  int _updating = 0;

  /// The generation a request that starts now belongs to.
  int get generation => _generation;

  /// Whether nothing invalidated the requests started in [generation].
  bool isCurrent(int generation) => generation == _generation;

  /// Whether an expired page on screen still waits for its update.
  bool get hasPendingUpdates => _updating > 0;

  /// Starts listening to the results of one page.
  StreamIterator<Fetched<PokemonPage>> listen(
    Stream<Fetched<PokemonPage>> results,
  ) {
    final iterator = StreamIterator(results);
    _listening.add(iterator);
    return iterator;
  }

  /// Stops listening to [results], once its request is over.
  void finish(StreamIterator<Fetched<PokemonPage>> results) {
    _listening.remove(results);
    unawaited(results.cancel());
  }

  /// Runs [update], the wait for the update of an expired page on screen,
  /// counting it in [hasPendingUpdates] while it lasts.
  Future<void> whileUpdating(Future<void> Function() update) async {
    _updating++;
    try {
      await update();
    } finally {
      _updating--;
    }
  }

  /// Cancels every request in flight and starts a new generation, which it
  /// returns.
  int invalidate() {
    _generation++;
    for (final results in _listening) {
      unawaited(results.cancel());
    }
    _listening.clear();
    return _generation;
  }
}
