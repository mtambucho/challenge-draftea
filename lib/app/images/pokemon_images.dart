import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:pokedex/app/images/image_cache.dart';

/// Where every remote Pokémon image of the app comes from, and how it is
/// kept: the single place that knows the image cache and what changes
/// between Web and the phones (spec, F3 and F6; decisions D18, D46 and
/// D47).
///
/// `main` creates it once and provides it; the widgets ask it for the image
/// to draw. Tests provide their own.
class PokemonImages {
  /// Creates the images over [cacheManager], the disk cache of iOS and
  /// Android; without one, nothing is kept by the app.
  ///
  /// With [decodesAtDisplaySize] images are decoded at the size they are
  /// shown; it defaults to the running platform.
  const new({this.cacheManager, this.decodesAtDisplaySize = !kIsWeb});

  /// The images of the running platform: through a disk cache on iOS and
  /// Android; on Web the browser fetches them and the service worker keeps
  /// the ones already seen (decision D38).
  factory platform() => PokemonImages(
    cacheManager: kIsWeb ? null : createPokemonImageCacheManager(),
  );

  /// The disk cache of images, or null when the app keeps none (Web).
  final BaseCacheManager? cacheManager;

  /// Whether images are decoded at the size they are shown (spec, F6). On
  /// Web the browser decodes the image and resizing does not apply.
  final bool decodesAtDisplaySize;

  /// The image at [url], through the image cache, decoded at [size] pixels
  /// where that saves memory.
  ImageProvider bitmap(String url, int size) => _resized(
    CachedNetworkImageProvider(url, cacheManager: cacheManager),
    size,
  );

  /// The animated image at [url]. Kept in memory only, never on disk: it
  /// weighs 1 to 3 MB (D46).
  ImageProvider animated(String url, int size) =>
      _resized(NetworkImage(url), size);

  ImageProvider _resized(ImageProvider image, int size) => decodesAtDisplaySize
      // Fits within the square, keeping the aspect ratio of the image.
      ? ResizeImage(
          image,
          width: size,
          height: size,
          policy: ResizeImagePolicy.fit,
        )
      : image;
}
