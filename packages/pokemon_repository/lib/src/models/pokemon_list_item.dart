import 'package:equatable/equatable.dart';

/// A Pokémon as shown in the list: id, name and sprite.
final class PokemonListItem extends Equatable {
  /// Creates the list item of the Pokémon with [id] and [name].
  const new({required this.id, required this.name});

  /// The Pokédex id, read from the API `url`. Not the position in the list.
  final int id;

  /// The API name, in lower case. The view formats it for display.
  final String name;

  /// URL of the 96 px sprite, derived from [id] without calling the detail
  /// endpoint.
  String get spriteUrl => spriteUrlFor(id);

  @override
  List<Object?> get props => [id, name];
}

/// The single place that builds a sprite URL.
///
/// It follows the file layout of the PokéAPI sprites repository, which is a
/// convention and not part of the API contract (decision D2). Some ids, mostly
/// above 10000, have no sprite: the view shows a placeholder.
String spriteUrlFor(int id) =>
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/$id.png';
