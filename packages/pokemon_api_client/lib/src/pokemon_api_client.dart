import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:pokemon_api_client/src/models/pokemon_detail_response.dart';
import 'package:pokemon_api_client/src/models/pokemon_list_response.dart';
import 'package:pokemon_api_client/src/pokemon_api_exception.dart';

/// Calls PokéAPI v2 and validates the shape of each response.
///
/// It throws only [PokemonApiException]s.
class PokemonApiClient {
  /// Creates a client. A [dio] instance can be passed in tests; otherwise one
  /// is created with the PokéAPI base URL and [timeout].
  new({Dio? dio, Duration timeout = defaultTimeout})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: timeout,
              receiveTimeout: timeout,
            ),
          );

  /// Base URL of PokéAPI v2.
  static const baseUrl = 'https://pokeapi.co/api/v2/';

  /// Time allowed to connect and, separately, to receive the response.
  static const defaultTimeout = Duration(seconds: 10);

  final Dio _dio;

  /// `GET /pokemon?limit={limit}&offset={offset}`.
  Future<PokemonListResponse> getPokemonList({
    required int limit,
    required int offset,
  }) async {
    final body = await _get(
      'pokemon',
      queryParameters: {'limit': limit, 'offset': offset},
    );
    return PokemonListResponse.fromJson(body);
  }

  /// `GET /pokemon/{id}/`, extracting only the fields used by the detail.
  Future<PokemonDetailResponse> getPokemon(int id) async {
    return PokemonDetailResponse.fromJson(await _get('pokemon/$id/'));
  }

  /// Performs a GET and returns the decoded JSON body.
  ///
  /// The body is requested as plain text and decoded here, so that invalid
  /// JSON is reported as a [PokemonApiFormatException] and not as a transport
  /// failure.
  Future<Object?> _get(
    String path, {
    Map<String, Object?>? queryParameters,
  }) async {
    final Response<String> response;
    try {
      response = await _dio.get<String>(
        path,
        queryParameters: queryParameters,
        options: Options(responseType: ResponseType.plain),
      );
    } on DioException catch (error) {
      throw _translate(error);
    }

    final status = response.statusCode;
    if (status != 200) throw PokemonApiHttpException(status ?? 0);

    final data = response.data;
    if (data == null) {
      throw const PokemonApiFormatException('Empty response body');
    }
    try {
      return jsonDecode(data);
    } on FormatException catch (error) {
      throw PokemonApiFormatException('Body is not JSON: ${error.message}');
    }
  }

  static PokemonApiException _translate(DioException error) {
    final status = error.response?.statusCode;
    if (status != null) return PokemonApiHttpException(status);
    return PokemonApiConnectionException(
      '${error.type.name}: ${error.message ?? error.error}',
    );
  }
}
