import 'dart:async';

import 'package:pokedex/data/api/api.dart';
import 'package:pokedex/data/cache/cache.dart';
import 'package:pokedex/data/repository/cache_mapping.dart';
import 'package:pokedex/data/repository/fetched.dart';
import 'package:pokedex/data/repository/models/pokemon_detail.dart';
import 'package:pokedex/data/repository/models/pokemon_list_item.dart';
import 'package:pokedex/data/repository/models/pokemon_page.dart';
import 'package:pokedex/data/repository/pokemon_repository_exception.dart';

/// Source of Pokémon data for the app: cache-first with a 24 h TTL and
/// stale-while-revalidate.
///
/// It returns domain models as streams of [Fetched] results and fails only
/// with [PokemonRepositoryException]s, delivered as stream errors.
///
/// - Saved and within the TTL: one result, without using the network.
/// - Saved and expired: two results. First the saved entry at once, marked
///   with [Fetched.isRevalidating]; then the outcome of the network request
///   (with a [networkTimeout]) described below.
/// - Not saved, or [watchPage] with `forceRefresh`: one result, the
///   outcome of the network request.
///
/// The outcome of a network request:
/// - A valid response replaces the saved entry and is delivered even if
///   saving it fails.
/// - The network failed for any reason other than a 404 (no response, an
///   HTTP error such as a 5xx or a 429, an invalid response) and there is a
///   saved entry: it is delivered, expired or not, marked with
///   [Fetched.staleBecause]. Without a saved entry, the error.
/// - A 404 takes precedence over saved data: a saved detail is deleted and
///   the stream fails with [PokemonNotFoundException].
///
/// Each stream does its work once it is listened to and ends after its last
/// result. Cancelling it while the network request is in flight drops the
/// rest of its results, but the request still completes and updates or
/// deletes the saved entry.
///
/// Requests for the same entry may be in flight together and end in any
/// order. The saved entry follows the request that started last among those
/// that changed it: the outcome of a request that started earlier is still
/// delivered to its listener, but no longer saved or used to delete.
///
/// Storage failures never reach the caller: a failed read is a miss and a
/// failed write or delete is ignored.
class PokemonRepository {
  /// Creates a repository that reads from [_apiClient] and keeps what it
  /// fetches in [_cache].
  ///
  /// [now] and [networkTimeout] are there for tests.
  new({
    required this._apiClient,
    required this._cache,
    DateTime Function()? now,
    this.networkTimeout = defaultNetworkTimeout,
  }) : _now = now ?? DateTime.now;

  /// Items per page. It is fixed because it is the cache key: changing it is
  /// an incompatible schema change that requires raising
  /// `PokemonCache.schemaVersion`.
  static const pageSize = 40;

  /// How long a saved entry is used without asking the network.
  static const cacheTtl = Duration(hours: 24);

  /// The longest a network request may take, start to end.
  static const defaultNetworkTimeout = Duration(seconds: 10);

  final PokemonApiClient _apiClient;
  final PokemonCache _cache;
  final DateTime Function() _now;

  /// How many network requests have started: the number of the latest one.
  int _requests = 0;

  /// For each entry, the number of the latest-started request that updated
  /// or deleted what is saved. It grows up to one item per page and detail
  /// visited while the app runs.
  final _lastChangedBy = <Object, int>{};

  /// The longest a network request may take before it counts as no
  /// response.
  final Duration networkTimeout;

  /// The page of the list that starts at [offset].
  ///
  /// [forceRefresh] goes to the network first even if the page is saved,
  /// current or not, so it delivers a single result. Pull-to-refresh passes
  /// it for the first page. If the network fails, the saved page is still
  /// delivered, marked like any other fallback: the caller decides whether
  /// to show it or keep what it has.
  Stream<Fetched<PokemonPage>> watchPage({
    required int offset,
    bool forceRefresh = false,
  }) {
    return _watch(
      readSaved: () async {
        final saved = await _read(() => _cache.readPage(offset));
        if (saved == null) return null;
        return (
          value: CacheMapping.fromCachedPage(saved),
          fetchedAt: saved.fetchedAt,
        );
      },
      fetch: (saved) => _fetchPage(offset, saved: saved),
      forceRefresh: forceRefresh,
    );
  }

  /// The detail of the Pokémon with [id].
  Stream<Fetched<PokemonDetail>> watchPokemon(int id) {
    return _watch(
      readSaved: () async {
        final saved = await _read(() => _cache.readDetail(id));
        if (saved == null) return null;
        final detail = CacheMapping.fromCachedDetail(saved);
        if (detail == null) return null;
        return (value: detail, fetchedAt: saved.fetchedAt);
      },
      fetch: (saved) => _fetchPokemon(id, saved: saved),
    );
  }

  /// The results for one entry, following the policy in the class
  /// documentation: [readSaved] finds the saved entry and [fetch] asks the
  /// network, falling back to the saved value it receives.
  ///
  /// A plain controller and not an `async*` function: an `async*` body that
  /// fails after its listener cancelled reports the error as unhandled, and
  /// a listener may leave while the request is in flight. Here, results and
  /// errors that arrive after a cancel are dropped.
  Stream<Fetched<T>> _watch<T>({
    required Future<({T value, DateTime fetchedAt})?> Function() readSaved,
    required Future<Fetched<T>> Function(T? saved) fetch,
    bool forceRefresh = false,
  }) {
    final controller = StreamController<Fetched<T>>();

    Future<void> run() async {
      final saved = await readSaved();
      if (saved != null && !forceRefresh) {
        if (_isFresh(saved.fetchedAt)) {
          controller.add(Fetched(saved.value, isFromCache: true));
          return;
        }
        controller.add(Fetched(saved.value, isRevalidating: true));
      }
      controller.add(await fetch(saved?.value));
    }

    controller.onListen = () => unawaited(
      run().catchError(controller.addError).whenComplete(controller.close),
    );
    return controller.stream;
  }

  /// Asks the network for the page at [offset] and saves it. If that fails
  /// for a reason other than a 404, [saved] is the fallback.
  Future<Fetched<PokemonPage>> _fetchPage(
    int offset, {
    required PokemonPage? saved,
  }) async {
    final request = ++_requests;
    final PokemonPage page;
    try {
      final response = await _guard(
        () => _apiClient.getPokemonList(limit: pageSize, offset: offset),
      );
      page = PokemonPage(
        items: [
          for (final entry in response.results)
            PokemonListItem(id: entry.id, name: entry.name),
        ],
        hasMore: response.hasNext,
      );
    } on PokemonRepositoryException catch (error) {
      if (saved != null && _allowsSavedData(error)) {
        return Fetched(saved, staleBecause: error);
      }
      rethrow;
    }

    await _store(
      (PokemonPage, offset),
      request,
      () => _cache.writePage(
        CacheMapping.toCachedPage(page, offset: offset, fetchedAt: _now()),
      ),
    );
    return Fetched(page);
  }

  /// Asks the network for the detail of [id] and saves it. If that fails
  /// for a reason other than a 404, [saved] is the fallback; a 404 deletes
  /// the saved detail.
  Future<Fetched<PokemonDetail>> _fetchPokemon(
    int id, {
    required PokemonDetail? saved,
  }) async {
    final entry = (PokemonDetail, id);
    final request = ++_requests;
    final PokemonDetail detail;
    try {
      final response = await _guard(() => _apiClient.getPokemon(id));
      detail = PokemonDetail(
        id: response.id,
        name: response.name,
        heightMetres: response.height / 10,
        weightKilograms: response.weight / 10,
        types: response.types,
        stats: response.stats,
        abilities: [
          for (final ability in response.abilities)
            PokemonAbility(name: ability.name, isHidden: ability.isHidden),
        ],
        artworkUrl: response.artworkUrl,
        animatedArtworkUrl: response.animatedArtworkUrl,
      );
    } on PokemonNotFoundException {
      // The 404 wins over the saved entry, which no longer exists remotely.
      await _store(entry, request, () => _cache.deleteDetail(id));
      rethrow;
    } on PokemonRepositoryException catch (error) {
      if (saved != null && _allowsSavedData(error)) {
        return Fetched(saved, staleBecause: error);
      }
      rethrow;
    }

    await _store(
      entry,
      request,
      () => _cache.writeDetail(
        CacheMapping.toCachedDetail(detail, fetchedAt: _now()),
      ),
    );
    return Fetched(detail);
  }

  /// Whether an entry fetched at [fetchedAt] is still within the TTL. A
  /// time in the future (the clock went back) counts as expired.
  bool _isFresh(DateTime fetchedAt) {
    final age = _now().difference(fetchedAt);
    return !age.isNegative && age < cacheTtl;
  }

  /// Saved data is a fallback for every failure except a 404, which says
  /// the resource no longer exists.
  static bool _allowsSavedData(PokemonRepositoryException error) =>
      error is! PokemonNotFoundException;

  static Future<T?> _read<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } on PokemonCacheException {
      return null;
    }
  }

  /// Runs [write], the change the network request numbered [request] makes
  /// to the saved [entry], unless a request that started later already
  /// changed it: this one carries older data. Changes are handed to the
  /// cache in the order they are accepted here, and it applies them in that
  /// order.
  ///
  /// Storage failures are ignored: the valid remote data is shown anyway.
  Future<void> _store(
    Object entry,
    int request,
    Future<void> Function() write,
  ) async {
    if ((_lastChangedBy[entry] ?? 0) > request) return;
    _lastChangedBy[entry] = request;
    try {
      await write();
    } on PokemonCacheException {
      // Nothing to do.
    }
  }

  /// Runs [request] within [networkTimeout] and translates client failures
  /// into repository errors.
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request().timeout(networkTimeout);
    } on TimeoutException catch (error) {
      throw PokemonNoResponseException(error);
    } on PokemonApiException catch (error) {
      throw switch (error) {
        PokemonApiConnectionException() => PokemonNoResponseException(error),
        PokemonApiHttpException(statusCode: 404) => PokemonNotFoundException(
          error,
        ),
        PokemonApiHttpException() => PokemonBadResponseException(error),
        PokemonApiFormatException() => PokemonBadResponseException(error),
      };
    }
  }
}
