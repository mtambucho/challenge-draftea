import 'package:equatable/equatable.dart';
import 'package:pokemon_repository/src/models/pokemon_list_item.dart';

/// Pokémon detail in display units, independent of the API and persistence.
final class PokemonDetail extends Equatable {
  /// Creates a detail. Collections are copied to preserve immutability.
  new({
    required this.id,
    required this.name,
    required this.heightMetres,
    required this.weightKilograms,
    required List<String> types,
    required Map<String, int> stats,
    required List<PokemonAbility> abilities,
    required this.artworkUrl,
    this.animatedArtworkUrl,
  }) : types = List.unmodifiable(types),
       stats = Map.unmodifiable(stats),
       abilities = List.unmodifiable(abilities);

  /// Pokémon identifier.
  final int id;

  /// Unformatted remote name.
  final String name;

  /// Height in metres.
  final double heightMetres;

  /// Weight in kilograms.
  final double weightKilograms;

  /// Type names ordered by API slot.
  final List<String> types;

  /// Six base stats in display order.
  final Map<String, int> stats;

  /// Abilities and their hidden flags.
  final List<PokemonAbility> abilities;

  /// Official artwork URL, or null when absent.
  final String? artworkUrl;

  /// Animated WebP of the 3D model, or null when absent. Details saved
  /// before it existed read it as null until they are updated.
  final String? animatedArtworkUrl;

  /// The SVG illustration of the list: the detail shows it when the
  /// animation cannot play (spec, F2).
  String get imageUrl => listImageUrlFor(id);

  /// The bitmap shown when [imageUrl] does not load.
  String get fallbackImageUrl => listFallbackImageUrlFor(id);

  /// Sum of the six base stats.
  int get totalStats => stats.values.fold(0, (sum, value) => sum + value);
  @override
  List<Object?> get props => [
    id,
    name,
    heightMetres,
    weightKilograms,
    types,
    stats,
    abilities,
    artworkUrl,
    animatedArtworkUrl,
  ];
}

/// An ability shown in the detail.
final class PokemonAbility extends Equatable {
  /// Creates an ability from its remote name and hidden flag.
  const new({required this.name, required this.isHidden});

  /// Unformatted remote name.
  final String name;

  /// Whether to show the hidden badge.
  final bool isHidden;
  @override
  List<Object?> get props => [name, isHidden];
}
