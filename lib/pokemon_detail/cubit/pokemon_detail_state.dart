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
  const new(this.pokemon, {this.savedDataFailure});
  final PokemonDetail pokemon;

  /// Set when [pokemon] is saved data shown because updating it failed; the
  /// view shows the saved-data banner for it. Only the repository with the
  /// cache (delivery 3, stage 2) reports saved data, so for now nothing sets
  /// it.
  final LoadFailure? savedDataFailure;

  @override
  List<Object?> get props => [pokemon, savedDataFailure];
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
