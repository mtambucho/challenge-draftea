import 'package:equatable/equatable.dart';

/// A Pokémon as shown in the list: id, name and image.
final class PokemonListItem extends Equatable {
  /// Creates the list item of the Pokémon with [id] and [name].
  const new({required this.id, required this.name});

  /// The Pokédex id, read from the API `url`. Not the position in the list.
  final int id;

  /// The API name, in lower case. The view formats it for display.
  final String name;

  /// URL of the official artwork (PNG), derived from [id] without calling
  /// the detail endpoint.
  String get imageUrl => artworkUrlFor(id);

  @override
  List<Object?> get props => [id, name];
}

const _spritesBase =
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon';

/// The single place that builds the URL of the official artwork of a
/// Pokémon, shown in the list and in the detail.
///
/// It follows the file layout of the PokéAPI sprites repository, which is a
/// convention and not part of the API contract (decision D2). Almost every
/// id has one (1,347 of 1,351); without it, the view shows a placeholder.
String artworkUrlFor(int id) => '$_spritesBase/other/official-artwork/$id.png';
