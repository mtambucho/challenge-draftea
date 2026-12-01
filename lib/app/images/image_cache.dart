import 'package:flutter/foundation.dart' show kIsWeb;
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

/// The cache for sprites and artwork: files in the app cache directory on
/// iOS and Android, which the operating system may clear.
///
/// Null on Web, where `cached_network_image` relies on the browser: there
/// the service worker keeps the images already seen (`web/pokedex_sw.js`,
/// decision D38).
final CacheManager? pokemonImageCacheManager = kIsWeb
    ? null
    : CacheManager(
        Config(
          'pokemonImages',
          maxNrOfCacheObjects: ImageCacheLimits.maxFiles,
          stalePeriod: ImageCacheLimits.maxAge,
        ),
      );
