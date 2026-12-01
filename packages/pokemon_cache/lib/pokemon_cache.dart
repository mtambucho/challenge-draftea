/// Local storage for Pokémon pages and details.
///
/// It only stores and returns entries with the time they were fetched. The
/// cache policy (TTL, when to use the network, what to do on failure) belongs
/// to `pokemon_repository`.
library;

export 'src/models/cached_detail.dart';
export 'src/models/cached_page.dart';
export 'src/pokemon_cache.dart' show PokemonCache;
export 'src/pokemon_cache_exception.dart';
