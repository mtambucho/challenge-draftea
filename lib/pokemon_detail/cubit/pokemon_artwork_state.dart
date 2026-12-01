part of 'pokemon_artwork_cubit.dart';

/// What the artwork square of the detail shows.
sealed class PokemonArtworkState extends Equatable {
  const new();

  @override
  List<Object?> get props => [];
}

/// Nothing to show yet: the detail or its image is loading, and the
/// Pokéball waits.
final class PokemonArtworkLoading extends PokemonArtworkState {
  const new();
}

/// The animated 3D model at [url].
final class PokemonArtworkAnimated extends PokemonArtworkState {
  const new(this.url);

  final String url;

  @override
  List<Object?> get props => [url];
}

/// The SVG illustration of the list card, at [url].
final class PokemonArtworkIllustration extends PokemonArtworkState {
  const new(this.url);

  final String url;

  @override
  List<Object?> get props => [url];
}

/// The still bitmap at [url]: the official artwork.
final class PokemonArtworkBitmap extends PokemonArtworkState {
  const new(this.url);

  final String url;

  @override
  List<Object?> get props => [url];
}

/// No image loads: the "Artwork unavailable" placeholder.
final class PokemonArtworkUnavailable extends PokemonArtworkState {
  const new();
}
