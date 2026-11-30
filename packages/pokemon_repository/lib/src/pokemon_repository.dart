import 'dart:async';

import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_cache/pokemon_cache.dart';
import 'package:pokemon_repository/src/cache_mapping.dart';
import 'package:pokemon_repository/src/fetched.dart';
import 'package:pokemon_repository/src/models/pokemon_detail.dart';
import 'package:pokemon_repository/src/models/pokemon_list_item.dart';
import 'package:pokemon_repository/src/models/pokemon_page.dart';
import 'package:pokemon_repository/src/pokemon_repository_exception.dart';

/// Source of Pokémon data for the app: cache-first with a 24 h TTL (spec,
/// F3; decision D3).
///
/// It returns domain models and throws only [PokemonRepositoryException]s.
///
/// - Saved and within the TTL: returned without using the network.
/// - Saved and expired, or not saved: the network, with a [networkTimeout].
///   A valid response replaces the saved entry and is returned even if
///   saving it fails.
/// - The network failed with no response, a server error (5xx) or an
///   invalid response, and there is a saved entry: it is returned, expired
///   or not, marked with [Fetched.staleBecause].
/// - A 404 takes precedence over saved data: a saved detail is deleted and
///   [PokemonNotFoundException] is thrown.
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
  /// `PokemonCache.schemaVersion` (spec, F3).
  static const pageSize = 40;

  /// How long a saved entry is used without asking the network.
  static const cacheTtl = Duration(hours: 24);

  /// The longest a network request may take, start to end.
  static const defaultNetworkTimeout = Duration(seconds: 10);

  final PokemonApiClient _apiClient;
  final PokemonCache _cache;
  final DateTime Function() _now;

  /// The longest a network request may take before it counts as no
  /// response.
  final Duration networkTimeout;

  /// The page of the list that starts at [offset].
  ///
  /// [forceRefresh] goes to the network even if the page is saved and
  /// current. Pull-to-refresh passes it for the first page. If the network
  /// fails, the saved page is still returned, marked like any other
  /// fallback: the caller decides whether to show it or keep what it has.
  Future<Fetched<PokemonPage>> fetchPage({
    required int offset,
    bool forceRefresh = false,
  }) async {
    final saved = await _read(() => _cache.readPage(offset));
    if (!forceRefresh && saved != null && _isFresh(saved.fetchedAt)) {
      return Fetched(CacheMapping.fromCachedPage(saved));
    }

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
        return Fetched(CacheMapping.fromCachedPage(saved), staleBecause: error);
      }
      rethrow;
    }

    await _write(
      () => _cache.writePage(
        CacheMapping.toCachedPage(page, offset: offset, fetchedAt: _now()),
      ),
    );
    return Fetched(page);
  }

  /// The detail of the Pokémon with [id].
  Future<Fetched<PokemonDetail>> fetchPokemon(int id) async {
    final savedEntry = await _read(() => _cache.readDetail(id));
    final saved = savedEntry == null
        ? null
        : CacheMapping.fromCachedDetail(savedEntry);
    if (saved != null && _isFresh(savedEntry!.fetchedAt)) {
      return Fetched(saved);
    }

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
      );
    } on PokemonNotFoundException {
      // The 404 wins over the saved entry, which no longer exists remotely.
      if (savedEntry != null) await _write(() => _cache.deleteDetail(id));
      rethrow;
    } on PokemonRepositoryException catch (error) {
      if (saved != null && _allowsSavedData(error)) {
        return Fetched(saved, staleBecause: error);
      }
      rethrow;
    }

    await _write(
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

  /// Saved data is a fallback only for transport failures, server errors
  /// (5xx) and invalid responses (spec, F3).
  static bool _allowsSavedData(PokemonRepositoryException error) {
    return switch (error) {
      PokemonNoResponseException() => true,
      PokemonNotFoundException() => false,
      PokemonBadResponseException(:final cause) => switch (cause) {
        PokemonApiHttpException(:final statusCode) => statusCode >= 500,
        _ => true,
      },
    };
  }

  static Future<T?> _read<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } on PokemonCacheException {
      return null;
    }
  }

  static Future<void> _write(Future<void> Function() write) async {
    try {
      await write();
    } on PokemonCacheException {
      // The valid remote data is shown anyway (spec, F3).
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
