import 'package:equatable/equatable.dart';

/// A Pokémon as shown in the list: id, name and image.
final class PokemonListItem extends Equatable {
  /// Creates the list item of the Pokémon with [id] and [name].
  const new({required this.id, required this.name});

  /// The Pokédex id, read from the API `url`. Not the position in the list.
  final int id;

  /// The API name, in lower case. The view formats it for display.
  final String name;

  /// URL of the vector illustration (SVG), derived from [id] without calling
  /// the detail endpoint. Not every Pokémon has one: see [fallbackImageUrl].
  String get imageUrl => listImageUrlFor(id);

  /// URL of the official artwork (PNG), shown when [imageUrl] does not load.
  String get fallbackImageUrl => listFallbackImageUrlFor(id);

  @override
  List<Object?> get props => [id, name];
}

const _spritesBase =
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon';

/// The single place that builds the URL of the list image: the "dream
/// world" SVG illustration.
///
/// It follows the file layout of the PokéAPI sprites repository, which is a
/// convention and not part of the API contract (decision D2). About a
/// quarter of the ids, mostly above 10000, have no SVG: the view then shows
/// [listFallbackImageUrlFor].
String listImageUrlFor(int id) => '$_spritesBase/other/dream-world/$id.svg';

/// The single place that builds the URL of the list fallback image: the
/// official artwork, which almost every id has. Without it either, the view
/// shows a placeholder.
String listFallbackImageUrlFor(int id) =>
    '$_spritesBase/other/official-artwork/$id.png';
