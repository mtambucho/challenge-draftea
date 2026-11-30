import 'package:pokemon_api_client/pokemon_api_client.dart';
import 'package:pokemon_repository/src/models/pokemon_detail.dart';
import 'package:pokemon_repository/src/models/pokemon_list_item.dart';
import 'package:pokemon_repository/src/models/pokemon_page.dart';
import 'package:pokemon_repository/src/pokemon_repository_exception.dart';

/// Source of Pokémon data for the app.
///
/// It returns domain models and throws only [PokemonRepositoryException]s.
/// For now it reads only from the network; the local cache (spec, F3) plugs
/// in here without changing the signatures its callers use.
class PokemonRepository {
  /// Creates a repository that reads from [_apiClient].
  new({required this._apiClient});

  /// Items per page. It is fixed because it will be the cache key: changing
  /// it is an incompatible schema change (spec, F3).
  static const pageSize = 40;

  final PokemonApiClient _apiClient;

  /// The page of the list that starts at [offset].
  ///
  /// [forceRefresh] asks for fresh data and skips any saved copy. It is what
  /// pull-to-refresh passes for the first page; until the cache exists every
  /// call goes to the network.
  Future<PokemonPage> fetchPage({
    required int offset,
    bool forceRefresh = false,
  }) async {
    final response = await _guard(
      () => _apiClient.getPokemonList(limit: pageSize, offset: offset),
    );
    return PokemonPage(
      items: [
        for (final entry in response.results)
          PokemonListItem(id: entry.id, name: entry.name),
      ],
      hasMore: response.hasNext,
    );
  }

  /// Fetches a detail by [id]. Currently network-only; cache policy will be
  /// implemented here without changing the Cubit or this signature.
  Future<PokemonDetail> fetchPokemon(int id) async {
    final response = await _guard(() => _apiClient.getPokemon(id));
    return PokemonDetail(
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
  }

  /// Runs [request] and translates client failures into repository errors.
  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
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
