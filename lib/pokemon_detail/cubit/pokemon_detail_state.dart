part of 'pokemon_detail_cubit.dart';

/// Why the detail could not be loaded, as far as the view needs to know
/// (spec, F3).
enum PokemonDetailFailure {
  /// No response, and the system reports that the device has no network.
  offline,

  /// No response, with a network available. Not "offline".
  noResponse,

  /// The server answered with an error or with an invalid body.
  badResponse,
}

/// Why the detail shows saved data that could not be updated (spec, F3).
enum PokemonDetailSavedData {
  /// The update got no response and the system reports no network.
  offline,

  /// Any other failure.
  couldNotUpdate,
}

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
  final PokemonDetailSavedData? savedData;
  @override
  List<Object?> get props => [pokemon, savedData];
}

final class PokemonDetailError extends PokemonDetailState {
  const new(this.failure);
  final PokemonDetailFailure failure;
  @override
  List<Object?> get props => [failure];
}

final class PokemonDetailNotFound extends PokemonDetailState {
  const new();
}
