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
  const new(this.pokemon, {this.savedData});
  final PokemonDetail pokemon;

  /// Set when [pokemon] is saved data that could not be updated.
  final SavedDataNotice? savedData;
  @override
  List<Object?> get props => [pokemon, savedData];
}

final class PokemonDetailError extends PokemonDetailState {
  const new(this.failure);
  final LoadFailure failure;
  @override
  List<Object?> get props => [failure];
}

final class PokemonDetailNotFound extends PokemonDetailState {
  const new();
}
