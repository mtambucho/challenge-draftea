import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Limits of the image cache on iOS and Android (spec, F3; decision D18).
///
/// The default limit is smaller than the number of Pokémon and would drop
/// the images of items already seen.
abstract final class ImageCacheLimits {
  /// Most image files kept on disk.
  static const maxFiles = 2000;

  /// How long an image file is kept since it was last used.
  static const maxAge = Duration(days: 30);
}

/// Creates the cache for the Pokémon images of iOS and Android: files in
/// the app cache directory, which the operating system may clear.
///
/// Not used on Web, where the browser fetches the images and the service
/// worker keeps the ones already seen (`web/pokedex_sw.js`, decision D38).
CacheManager createPokemonImageCacheManager() => CacheManager(
  Config(
    'pokemonImages',
    maxNrOfCacheObjects: ImageCacheLimits.maxFiles,
    stalePeriod: ImageCacheLimits.maxAge,
  ),
);
