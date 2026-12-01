import 'package:equatable/equatable.dart';
import 'package:pokedex/data/repository/models/pokemon_list_item.dart';

/// One page of the Pokémon list.
final class PokemonPage extends Equatable {
  /// Creates a page with its [items] and whether the server has more.
  const new({required this.items, required this.hasMore});

  /// The items of the page, in the server order.
  final List<PokemonListItem> items;

  /// Whether the server reports a next page (`next != null`). It is the only
  /// signal of the end of the list.
  final bool hasMore;

  @override
  List<Object?> get props => [items, hasMore];
}
