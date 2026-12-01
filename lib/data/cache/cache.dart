/// Local storage for Pokémon pages and details.
///
/// It only stores and returns entries with the time they were fetched. The
/// cache policy (TTL, when to use the network, what to do on failure) belongs
/// to `lib/data/repository/`.
library;

export 'models/cached_detail.dart';
export 'models/cached_page.dart';
export 'pokemon_cache.dart' show PokemonCache;
export 'pokemon_cache_exception.dart';
