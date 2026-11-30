import 'package:pokemon_api_client/src/pokemon_api_exception.dart';

/// One page of `GET /pokemon?limit={n}&offset={m}`.
final class PokemonListResponse {
  /// Creates a page with its [results] and the [next] page URL.
  const new({required this.results, required this.next});

  /// Parses and validates the decoded JSON body of the list endpoint.
  ///
  /// Throws a [PokemonApiFormatException] if a required field is missing or
  /// has the wrong type, or if the id cannot be read from an item `url`.
  factory fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const PokemonApiFormatException('List body is not an object');
    }
    // `next: null` marks the last page; a missing key is a malformed body,
    // not the end of the list.
    if (!json.containsKey('next')) {
      throw const PokemonApiFormatException('List body has no "next"');
    }
    final next = json['next'];
    if (next != null && next is! String) {
      throw const PokemonApiFormatException('"next" is not a string or null');
    }
    final results = json['results'];
    if (results is! List<Object?>) {
      throw const PokemonApiFormatException('"results" is not a list');
    }
    return PokemonListResponse(
      results: [for (final item in results) PokemonListEntry.fromJson(item)],
      next: next as String?,
    );
  }

  /// The items of this page, in the order the API returned them.
  final List<PokemonListEntry> results;

  /// URL of the next page, or `null` on the last page.
  final String? next;

  /// Whether the server reports more pages after this one. It is the only
  /// signal of the end of the list.
  bool get hasNext => next != null;
}

/// One item of the list endpoint: its id and name.
final class PokemonListEntry {
  /// Creates an entry for the Pokémon with [id] and [name].
  const new({required this.id, required this.name});

  /// Parses an item of `results`, reading the id from its `url`.
  factory fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const PokemonApiFormatException('List item is not an object');
    }
    final name = json['name'];
    final url = json['url'];
    if (name is! String || name.isEmpty) {
      throw const PokemonApiFormatException('List item has no "name"');
    }
    if (url is! String) {
      throw PokemonApiFormatException('List item "$name" has no "url"');
    }
    return PokemonListEntry(id: idFromUrl(url), name: name);
  }

  /// The Pokémon id. It is not the position in the list: ids jump from 1025
  /// to 10001.
  final int id;

  /// The API name, in lower case (for example `mr-mime`).
  final String name;

  static final _idPattern = RegExp(r'/pokemon/(\d+)/?$');

  /// Reads the id from the last segment of a Pokémon [url], such as
  /// `https://pokeapi.co/api/v2/pokemon/25/`.
  static int idFromUrl(String url) {
    final match = _idPattern.firstMatch(url);
    final id = match == null ? null : int.tryParse(match.group(1)!);
    if (id == null || id <= 0) {
      throw PokemonApiFormatException('No Pokémon id in "$url"');
    }
    return id;
  }
}
