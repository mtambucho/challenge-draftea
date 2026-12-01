import 'package:pokemon_api_client/src/pokemon_api_exception.dart';

/// The six base stats in display order, independently of response order.
const pokemonStatNames = [
  'hp',
  'attack',
  'defense',
  'special-attack',
  'special-defense',
  'speed',
];

/// Only the fields consumed from `GET /pokemon/{id}/`.
final class PokemonDetailResponse {
  /// Creates a validated detail response, using API units.
  const new({
    required this.id,
    required this.name,
    required this.height,
    required this.weight,
    required this.types,
    required this.stats,
    required this.abilities,
    required this.artworkUrl,
    this.animatedArtworkUrl,
  });

  /// Validates the fields the detail cannot be shown without. An explicitly
  /// null artwork and an empty list of abilities are permitted.
  factory fromJson(Object? json) {
    final body = _object(json);
    final types = <(int, String)>[];
    for (final raw in _list(body['types'])) {
      final type = _object(raw);
      types.add((
        _integer(type['slot'], minimum: 1),
        _name(_object(type['type'])['name']),
      ));
    }
    if (types.isEmpty) {
      throw const PokemonApiFormatException('Expected types');
    }
    types.sort((a, b) => a.$1.compareTo(b.$1));
    final stats = <String, int>{};
    for (final raw in _list(body['stats'])) {
      final stat = _object(raw);
      final name = _name(_object(stat['stat'])['name']);
      if (!pokemonStatNames.contains(name) || stats.containsKey(name)) {
        throw const PokemonApiFormatException('Invalid base stat');
      }
      stats[name] = _integer(stat['base_stat']);
    }
    if (stats.length != pokemonStatNames.length) {
      throw const PokemonApiFormatException('Expected six base stats');
    }
    final abilities = <PokemonAbilityResponse>[];
    for (final raw in _list(body['abilities'])) {
      final ability = _object(raw);
      final hidden = ability['is_hidden'];
      if (hidden is! bool) {
        throw const PokemonApiFormatException('Invalid is_hidden');
      }
      abilities.add(
        PokemonAbilityResponse(
          name: _name(_object(ability['ability'])['name']),
          isHidden: hidden,
        ),
      );
    }
    final artwork = _object(
      _object(_object(body['sprites'])['other'])['official-artwork'],
    );
    if (!artwork.containsKey('front_default')) {
      throw const PokemonApiFormatException('Missing artwork field');
    }
    final url = artwork['front_default'];
    if (url != null && url is! String) {
      throw const PokemonApiFormatException('Invalid artwork URL');
    }
    return PokemonDetailResponse(
      id: _integer(body['id'], minimum: 1),
      name: _name(body['name']),
      height: _integer(body['height']),
      weight: _integer(body['weight']),
      // A set, so a type repeated in the response is shown once.
      types: List.unmodifiable({for (final type in types) type.$2}),
      stats: Map.unmodifiable({
        for (final name in pokemonStatNames) name: stats[name],
      }),
      abilities: List.unmodifiable(abilities),
      artworkUrl: url as String?,
      animatedArtworkUrl: _animatedArtwork(body['sprites']),
    );
  }

  /// The animated 3D model of the latest games, if the response has one:
  /// Scarlet/Violet first, then Legends: Z-A. Never a reason to reject the
  /// response (D35): anything unexpected reads as no animation.
  static String? _animatedArtwork(Object? sprites) {
    final generation = switch (sprites) {
      {'versions': {'generation-ix': final Map<String, Object?> generation}} =>
        generation,
      _ => null,
    };
    for (final game in const ['scarlet-violet', 'legends-za']) {
      if (generation?[game] case {'front_default': final String url}
          when url.isNotEmpty) {
        return url;
      }
    }
    return null;
  }

  /// Pokémon identifier.
  final int id;

  /// Unformatted remote name.
  final String name;

  /// Height in decimetres.
  final int height;

  /// Weight in hectograms.
  final int weight;

  /// Type names ordered by slot.
  final List<String> types;

  /// Six base stats, in [pokemonStatNames] order.
  final Map<String, int> stats;

  /// Abilities including the hidden flag.
  final List<PokemonAbilityResponse> abilities;

  /// Official artwork, or null when unavailable.
  final String? artworkUrl;

  /// Animated WebP of the 3D model, or null when the response has none.
  final String? animatedArtworkUrl;
}

/// An ability as returned by the detail endpoint.
final class PokemonAbilityResponse {
  /// Creates an ability with its remote [name] and hidden flag.
  const new({required this.name, required this.isHidden});

  /// Unformatted remote name.
  final String name;

  /// Whether this is the hidden ability.
  final bool isHidden;
}

Map<String, Object?> _object(Object? value) {
  if (value is Map<String, Object?>) return value;
  throw const PokemonApiFormatException('Expected object');
}

List<Object?> _list(Object? value) {
  if (value is List<Object?>) return value;
  throw const PokemonApiFormatException('Expected list');
}

String _name(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value;
  throw const PokemonApiFormatException('Expected name');
}

int _integer(Object? value, {int minimum = 0}) {
  if (value is int && value >= minimum) return value;
  throw const PokemonApiFormatException('Expected nonnegative integer');
}
