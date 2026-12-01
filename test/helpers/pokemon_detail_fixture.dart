import 'package:pokemon_repository/pokemon_repository.dart';

PokemonDetail pokemonDetailFixture({
  String? artworkUrl,
  String? animatedArtworkUrl,
  List<PokemonAbility> abilities = const [
    PokemonAbility(name: 'static', isHidden: false),
    PokemonAbility(name: 'lightning-rod', isHidden: true),
  ],
}) => PokemonDetail(
  id: 25,
  name: 'pikachu',
  heightMetres: 0.4,
  weightKilograms: 6,
  types: const ['electric'],
  stats: const {
    'hp': 35,
    'attack': 55,
    'defense': 40,
    'special-attack': 50,
    'special-defense': 50,
    'speed': 90,
  },
  abilities: abilities,
  artworkUrl: artworkUrl,
  animatedArtworkUrl: animatedArtworkUrl,
);
