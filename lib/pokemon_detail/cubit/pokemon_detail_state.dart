part of 'pokemon_detail_cubit.dart';

sealed class PokemonDetailState extends Equatable {
  const new();
  @override
  List<Object?> get props => [];
}

final class PokemonDetailLoading extends PokemonDetailState {
  const new();
}

final class PokemonDetailLoaded extends PokemonDetailState {
  const new(this.pokemon);
  final PokemonDetail pokemon;
  @override
  List<Object?> get props => [pokemon];
}

final class PokemonDetailError extends PokemonDetailState {
  const new({required this.noResponse});
  final bool noResponse;
  @override
  List<Object?> get props => [noResponse];
}

final class PokemonDetailNotFound extends PokemonDetailState {
  const new();
}
